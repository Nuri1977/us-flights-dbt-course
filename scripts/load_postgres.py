"""Load the Parquet files in data/ into Postgres schema raw (the prod target), table by table.

Run it with the Python that Rosetta DBT Studio installed (it has duckdb and psycopg2), from the project folder:
  python scripts/load_postgres.py
  python scripts/load_postgres.py --only flights --months 2024-12:2024-12 --append

Connection: PGHOST, PGPORT, PGUSER, PGDATABASE (defaults localhost, 5432, dbt_user, us_flights).
The password comes from DBT_PG_PASSWORD: the environment, or else the project's .env file (as dbt reads it);
never from the command line.
"""
import argparse
import os
import sys
import tempfile
from pathlib import Path

import duckdb
import psycopg2

ROOT = Path(__file__).resolve().parent.parent
PG_TYPES = {
    "BIGINT": "bigint", "INTEGER": "integer", "SMALLINT": "smallint", "DOUBLE": "double precision", "FLOAT": "real",
    "VARCHAR": "text", "DATE": "date", "TIMESTAMP": "timestamp", "BOOLEAN": "boolean",
}


def tables(data, faa_release):
    faa = data / "faa" / faa_release
    return {
        "airports": [data / "ourairports" / "airports.parquet"],
        "countries": [data / "ourairports" / "countries.parquet"],
        "regions": [data / "ourairports" / "regions.parquet"],
        "aircraft_registry": [faa / "aircraft_registry.parquet"],
        "aircraft_models": [faa / "aircraft_models.parquet"],
        "aircraft_engines": [faa / "aircraft_engines.parquet"],
        "weather_daily": [data / "weather" / "weather_daily.parquet"],
        "flights": sorted((data / "flights").glob("flights_*.parquet")),
    }


def pg_type(t):
    t = str(t)
    if t.startswith("DECIMAL"):
        return "numeric"
    return PG_TYPES.get(t, "text")


def load(pg, con, table, files, append):
    names = "[" + ", ".join(f"'{f}'" for f in files) + "]"
    # one schema for all files (BTS months can differ slightly), taken from DuckDB's union_by_name view
    rel = con.sql(f"select * from read_parquet({names}, union_by_name=true) limit 0")
    cols = list(zip(rel.columns, rel.types))
    cur = pg.cursor()
    cur.execute("create schema if not exists raw")
    if not append:
        cur.execute(f'drop table if exists raw."{table}"')
        cur.execute(f'create table raw."{table}" (' + ", ".join(f'"{c}" {pg_type(t)}' for c, t in cols) + ")")
    pg.commit()
    select = ", ".join(f'"{c}"' for c, _ in cols)
    total = 0
    for f in files:
        with tempfile.NamedTemporaryFile(suffix=".csv") as tmp:
            con.sql(f"copy (select {select} from read_parquet(['{f}'], union_by_name=true)) to '{tmp.name}' (format csv, header false)")
            with open(tmp.name) as fh:
                cur.copy_expert(f'copy raw."{table}" ({select}) from stdin with (format csv)', fh)
            total += cur.rowcount
        pg.commit()
        print(f"  {Path(f).name}: loaded")
    cur.execute(f'select count(*) from raw."{table}"')
    print(f"raw.{table}: {cur.fetchone()[0]:,} rows")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", help="one table, e.g. flights")
    ap.add_argument("--months", help="flights months first:last, e.g. 2024-12:2024-12 (with --append)")
    ap.add_argument("--append", action="store_true", help="add rows instead of recreating the table")
    ap.add_argument("--faa-release", help="FAA download date folder (default: the newest in data/faa/releases.txt)")
    ap.add_argument("--data-dir", default=str(ROOT / "data"))
    a = ap.parse_args()
    data = Path(a.data_dir)
    if "DBT_PG_PASSWORD" not in os.environ and (ROOT / ".env").exists():
        for line in (ROOT / ".env").read_text().splitlines():
            key, sep, value = line.partition("=")
            if sep and key.strip() == "DBT_PG_PASSWORD":
                os.environ["DBT_PG_PASSWORD"] = value.strip().strip('"')
    if "DBT_PG_PASSWORD" not in os.environ:
        sys.exit("Set DBT_PG_PASSWORD, or put it in .env in the project folder.")
    release = a.faa_release or (data / "faa" / "releases.txt").read_text().split()[-1]
    todo = tables(data, release)
    if a.months:
        first, last = (m.replace("-", "_") for m in a.months.split(":"))
        todo["flights"] = [f for f in todo["flights"] if first <= f.stem.removeprefix("flights_") <= last]
    if a.only:
        todo = {a.only: todo[a.only]}
    pg = psycopg2.connect(host=os.environ.get("PGHOST", "localhost"), port=os.environ.get("PGPORT", "5432"),
                          user=os.environ.get("PGUSER", "dbt_user"), dbname=os.environ.get("PGDATABASE", "us_flights"),
                          password=os.environ["DBT_PG_PASSWORD"])
    con = duckdb.connect()
    for table, files in todo.items():
        print(f"raw.{table}: {len(files)} file(s)")
        load(pg, con, table, files, a.append)
    pg.close()


if __name__ == "__main__":
    main()
