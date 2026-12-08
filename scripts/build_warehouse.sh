#!/bin/bash
# Build us_flights.duckdb, the warehouse published as a release asset, from the Parquet files in data/.
# Raw tables are real tables here (not a view over data/), so the file works on its own.
set -e
export DBT_PROFILES_DIR="${DBT_PROFILES_DIR:-.}" DBT_DUCKDB_PATH=build.duckdb DBT_THREADS=1
rm -f build.duckdb us_flights.duckdb
python - <<'PY'
import os, duckdb
c = duckdb.connect(os.environ["DBT_DUCKDB_PATH"])
c.execute("create schema raw")
c.execute("create table raw.flights as select * from read_parquet('data/flights/*.parquet', union_by_name = true)")
for table, path in [("airports", "ourairports/airports"), ("countries", "ourairports/countries"), ("regions", "ourairports/regions"),
                    ("aircraft_registry", "faa/2026-11-30/aircraft_registry"), ("aircraft_models", "faa/2026-11-30/aircraft_models"),
                    ("aircraft_engines", "faa/2026-11-30/aircraft_engines"), ("weather_daily", "weather/weather_daily")]:
    c.execute(f"create table raw.{table} as select * from 'data/{path}.parquet'")
PY
dbt deps
dbt build                      # one thread: parallel table swaps collide on DuckDB
# the second FAA release, then a second snapshot run: the register's history
dbt run-operation --sql "create or replace table raw.aircraft_registry as select * from 'data/faa/2026-12-05/aircraft_registry.parquet'; commit"
dbt snapshot

# copy into a compact us_flights.duckdb, and make the views work under any attach name
python - <<'PY'
import re, duckdb
c = duckdb.connect()
c.execute("attach 'build.duckdb' as src (read_only); attach 'us_flights.duckdb' as dst; copy from database src to dst; detach src")
c.execute("use dst")
todo = {v: re.sub(r"(?i)^CREATE VIEW", "CREATE OR REPLACE VIEW", re.sub(r'"?build"?\.', "", sql).strip())
        for v, sql in c.sql("select view_name, sql from duckdb_views() where not internal and database_name = 'dst'").fetchall()}
for _ in range(10):  # views that read other views: retry until all bind
    for v in list(todo):
        try:
            c.execute(todo[v]); del todo[v]
        except duckdb.Error:
            pass
c.execute("checkpoint")
PY
rm -f build.duckdb
echo "us_flights.duckdb is ready"
