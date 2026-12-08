# US Flights dbt project

[![dbt CI](https://github.com/Nuri1977/us-flights-dbt-course/actions/workflows/ci.yml/badge.svg)](https://github.com/Nuri1977/us-flights-dbt-course/actions/workflows/ci.yml)
[![docs](https://img.shields.io/badge/docs-live-7fc8ff)](https://nuri1977.github.io/us-flights-dbt-course/)

A dbt project on every US domestic flight of 2023 and 2024, almost 14 million of them, joined with airports, the FAA aircraft register and NOAA weather.
DuckDB for development, Postgres for production, built in Rosetta DBT Studio, one commit per lesson of the course **dbt by the Docs: US Flights with DuckDB and Postgres**.

| What | How | Where to look |
|---|---|---|
| Pipeline | 8 sources → 4 staging views → 2 intermediate models → 6 marts (star schema) | `models/` |
| Marts | `fct_flights` (incremental, contract), `dim_date`, `dim_airports`, `dim_carriers` (2 versions), `agg_carrier_monthly_otp`, `agg_route_daily` (microbatch) | `models/marts/` |
| Tests | 36 data tests, 2 unit tests, a model contract | `models/**/_*.yml`, `tests/` |
| History | a snapshot of the FAA register (check strategy) | `snapshots/` |
| Semantic Layer | 2 semantic models, 7 metrics, 1 saved query (MetricFlow) | `models/marts/_marts__models.yml`, `models/marts/_saved_queries.yml` |
| Governance | groups, access levels, versions | `dbt_project.yml`, `models/_groups.yml` |
| Docs | dbt docs with the lineage graph | [docs site](https://nuri1977.github.io/us-flights-dbt-course/) |
| CI | `dbt build --empty` on every push, docs deployed to Pages | `.github/workflows/` |
| Environments | dev and ci on DuckDB, prod on Postgres | `profiles.yml` |
| Warehouse | `us_flights.duckdb`, a release asset | [Releases](https://github.com/Nuri1977/us-flights-dbt-course/releases/tag/warehouse) |
| Data | 35 Parquet files (371 MB), in the repo | `data/` |

## Query the warehouse

In the DuckDB CLI or any DuckDB client, without downloading anything first:

```sql
install httpfs; load httpfs;
attach 'https://github.com/Nuri1977/us-flights-dbt-course/releases/download/warehouse/us_flights.duckdb' as flights (read_only);

select carrier_name, flight_month, flights, pct_on_time
from flights.main.carrier_on_time_monthly
order by flight_month desc, pct_on_time desc
limit 10;
```

The file holds the raw tables, every staging, intermediate and mart model, the seeds and the FAA register snapshot
(releases of 30 November and 5 December 2026). Download it once if you query it often: it is about 1.6 GB.

## Run it yourself

Clone the repository and open the folder in [Rosetta DBT Studio](https://rosettadb.io/download-dbtstudio.html).
The raw Parquet files are in `data/`; `scripts/load_duckdb.sql` loads them into the dev database (Lesson 6).

Or from a terminal, the way the warehouse release was built:

```bash
pip install -r requirements.txt
bash scripts/build_warehouse.sh        # creates us_flights.duckdb from data/ and runs dbt build
```

MetricFlow queries need `pip install dbt-metricflow`, then for example:

```bash
dbt parse
mf query --metrics flights,on_time_rate --group-by metric_time__month --order metric_time__month
```

Postgres (the `prod` target) reads its password from `DBT_ENV_SECRET_PG_PASSWORD`; `scripts/load_postgres.py` loads the same data.

## Data

* Flights: Bureau of Transportation Statistics, On-Time Performance (TranStats): https://www.transtats.bts.gov/
* Aircraft: FAA aircraft registration database: https://www.faa.gov/licenses_certificates/aircraft_certification/aircraft_registry/releasable_aircraft_download
* Weather: NOAA GHCN-Daily: https://www.ncei.noaa.gov/products/land-based-station/global-historical-climatology-network-daily
* Airports: OurAirports (public domain): https://ourairports.com/data/

`scripts/download_data.py` downloads everything again.

## Course

dbt by the Docs: US Flights with DuckDB and Postgres, on the Dev Forge YouTube channel.
43 lessons that follow the dbt v1.12 documentation; every lesson ends with a commit in this repository.
