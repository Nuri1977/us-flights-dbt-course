"""Download the raw data for the us_flights dbt project and save it as Parquet under data/.

Sources
  flights    BTS TranStats, Reporting Carrier On-Time Performance (one zip per month)
  faa        FAA Releasable Aircraft Database: MASTER, ACFTREF, ENGINE (one folder per download date)
  airports   OurAirports airports, countries, regions (GitHub Pages data mirror)
  weather    NOAA GHCN-Daily on AWS open data, one file per station in seeds/airport_stations.csv

Run it with the Python that Rosetta DBT Studio installed (it already has duckdb):
  python scripts/download_data.py                       # everything, flights 2023-01..2024-11
  python scripts/download_data.py --only flights --months 2024-12:2024-12
  python scripts/download_data.py --only faa            # a new FAA release (for the snapshot lesson)

Data never goes into git: data/ is in .gitignore. This script is the source of truth.
"""
import argparse
import csv
import datetime as dt
import io
import shutil
import time
import urllib.request
import zipfile
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parent.parent
UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36"
BTS = "https://transtats.bts.gov/PREZIP/On_Time_Reporting_Carrier_On_Time_Performance_1987_present_{y}_{m}.zip"
FAA = "https://registry.faa.gov/database/ReleasableAircraft.zip"
OURAIRPORTS = "https://davidmegginson.github.io/ourairports-data/{name}.csv"
GHCN = "https://noaa-ghcn-pds.s3.amazonaws.com/csv/by_station/{station}.csv"
PRIVATE_FAA_COLUMNS = {"name", "street", "street2", "other_names1", "other_names2", "other_names3", "other_names4", "other_names5"}
WEATHER_ELEMENTS =("PRCP", "SNOW", "SNWD", "TMAX", "TMIN", "AWND", "WSF2", "WT01", "WT03", "WT08")


def fetch(url, dest, tries=5):
    """Download url to dest with a browser user agent; retry, because BTS and FAA sometimes refuse scripts."""
    dest.parent.mkdir(parents=True, exist_ok=True)
    for attempt in range(1, tries + 1):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": UA})
            with urllib.request.urlopen(req, timeout=300) as r, open(dest, "wb") as f:
                shutil.copyfileobj(r, f, length=1 << 20)
            # a cut-off download still starts like a zip: check the whole file before using it
            if dest.suffix == ".zip":
                with zipfile.ZipFile(dest) as zf:
                    if zf.testzip() is not None:
                        raise zipfile.BadZipFile("corrupt member")
            return dest
        except Exception as e:  # noqa: BLE001
            print(f"  try {attempt}/{tries} failed: {e}")
            time.sleep(5 * attempt)
    raise SystemExit(f"could not download {url}")


def months(spec):
    a, b = spec.split(":")
    y, m = map(int, a.split("-"))
    y2, m2 = map(int, b.split("-"))
    while (y, m) <= (y2, m2):
        yield y, m
        y, m = (y + 1, 1) if m == 12 else (y, m + 1)


def flights(data, spec):
    con = duckdb.connect()
    for y, m in months(spec):
        out = data / "flights" / f"flights_{y}_{m:02d}.parquet"
        if out.exists():
            print(f"flights {y}-{m:02d}: already there")
            continue
        print(f"flights {y}-{m:02d}: downloading")
        z = fetch(BTS.format(y=y, m=m), data / "tmp" / f"bts_{y}_{m}.zip")
        with zipfile.ZipFile(z) as zf:
            name = next(n for n in zf.namelist() if n.lower().endswith(".csv"))
            csv_path = Path(zf.extract(name, data / "tmp"))
        out.parent.mkdir(parents=True, exist_ok=True)
        # every BTS row ends with a comma, so DuckDB sees one empty extra column: drop it
        rel = con.read_csv(str(csv_path), header=True, sample_size=-1)
        keep = [c for c in rel.columns if c.strip() and not c.startswith("column")]
        con.sql(f"copy (select {', '.join(chr(34) + c + chr(34) for c in keep)} from rel) to '{out}' (format parquet, compression zstd)")
        print(f"  {con.sql(f'select count(*) from read_parquet({chr(39)}{out}{chr(39)})').fetchone()[0]:,} rows, {len(keep)} columns")
        csv_path.unlink()
        z.unlink()


def faa(data):
    today = dt.date.today().isoformat()
    folder = data / "faa" / today
    if folder.exists():
        print(f"faa {today}: already there")
        return
    print(f"faa {today}: downloading")
    z = fetch(FAA, data / "tmp" / "faa.zip")
    con = duckdb.connect()
    with zipfile.ZipFile(z) as zf:
        for member, table in (("MASTER.txt", "aircraft_registry"), ("ACFTREF.txt", "aircraft_models"), ("ENGINE.txt", "aircraft_engines")):
            raw = zf.read(member).decode("utf-8-sig", errors="replace")
            rows = list(csv.reader(io.StringIO(raw)))
            header = [h.strip().lower().replace(" ", "_").replace("-", "_").replace("(", "").replace(")", "") for h in rows[0]]
            header = [h for h in header if h]  # FAA lines end with a comma too
            tmp = data / "tmp" / f"{table}.csv"
            with open(tmp, "w", newline="") as f:
                w = csv.writer(f)
                w.writerow(header + ["release_date"])
                for r in rows[1:]:
                    if r:
                        w.writerow([v.strip() for v in r[: len(header)]] + [today])
            folder.mkdir(parents=True, exist_ok=True)
            out = folder / f"{table}.parquet"
            # owners are often private people: leave out names and street addresses (city, state, country stay)
            drop = [c for c in header if c in PRIVATE_FAA_COLUMNS]
            select = f"* exclude ({', '.join(drop)})" if drop else "*"
            con.sql(f"copy (select {select} from read_csv('{tmp}', all_varchar=true, header=true)) to '{out}' (format parquet, compression zstd)")
            print(f"  {table}: {len(rows) - 1:,} rows")
            tmp.unlink()
    z.unlink()
    with open(data / "faa" / "releases.txt", "a") as f:
        f.write(today + "\n")


def airports(data):
    con = duckdb.connect()
    for name in ("airports", "countries", "regions"):
        tmp = fetch(OURAIRPORTS.format(name=name), data / "tmp" / f"{name}.csv")
        out = data / "ourairports" / f"{name}.parquet"
        out.parent.mkdir(parents=True, exist_ok=True)
        con.sql(f"copy (select * from read_csv('{tmp}', header=true, sample_size=-1)) to '{out}' (format parquet, compression zstd)")
        print(f"{name}: {con.sql(f'select count(*) from read_parquet({chr(39)}{out}{chr(39)})').fetchone()[0]:,} rows")
        tmp.unlink()


def weather(data, first="2023-01-01", last="2025-01-31"):
    stations_csv = ROOT / "seeds" / "airport_stations.csv"
    with open(stations_csv) as f:
        stations = [r["station_id"] for r in csv.DictReader(f)]
    con = duckdb.connect()
    parts = []
    for s in stations:
        tmp = fetch(GHCN.format(station=s), data / "tmp" / f"{s}.csv")
        part = data / "tmp" / f"{s}.parquet"
        elements = ", ".join(f"'{e}'" for e in WEATHER_ELEMENTS)
        con.sql(f"""
            copy (
              select id as station_id, strptime(date, '%Y%m%d')::date as obs_date, element, data_value,
                     m_flag, q_flag, s_flag
              from read_csv('{tmp}', header=true, all_varchar=true)
              where date between '{first.replace('-', '')}' and '{last.replace('-', '')}' and element in ({elements})
            ) to '{part}' (format parquet)""")
        parts.append(str(part))
        tmp.unlink()
    out = data / "weather" / "weather_daily.parquet"
    out.parent.mkdir(parents=True, exist_ok=True)
    con.sql(f"copy (select * from read_parquet({parts}) order by station_id, obs_date, element) to '{out}' (format parquet, compression zstd)")
    for p in parts:
        Path(p).unlink()
    print(f"weather: {con.sql(f'select count(*) from read_parquet({chr(39)}{out}{chr(39)})').fetchone()[0]:,} rows from {len(stations)} stations")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", choices=["flights", "faa", "airports", "weather", "all"], default="all")
    ap.add_argument("--months", default="2023-01:2024-11", help="flights months, first:last (2024-12 is held back for the incremental lesson)")
    ap.add_argument("--data-dir", default=str(ROOT / "data"))
    a = ap.parse_args()
    data = Path(a.data_dir)
    data.mkdir(parents=True, exist_ok=True)
    if a.only in ("airports", "all"):
        airports(data)
    if a.only in ("faa", "all"):
        faa(data)
    if a.only in ("weather", "all"):
        weather(data)
    if a.only in ("flights", "all"):
        flights(data, a.months)
    try:
        (data / "tmp").rmdir()  # only when empty: another run may still be using it
    except OSError:
        pass


if __name__ == "__main__":
    main()
