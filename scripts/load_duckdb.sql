-- Load data/ into the dev database: us_flights_dev.duckdb, schema raw.
-- Run it statement by statement in Studio's SQL Editor, connection us_flights_dev.
-- The SQL Editor does not run in the project folder, so the paths are absolute:
-- replace /home/learner/rosetta-dbt-studio-projects with your projects folder.

create schema if not exists raw;

create or replace view raw.flights as
select * from read_parquet('/home/learner/rosetta-dbt-studio-projects/us_flights/data/flights/*.parquet', union_by_name = true);

create or replace table raw.airports as select * from '/home/learner/rosetta-dbt-studio-projects/us_flights/data/ourairports/airports.parquet';
create or replace table raw.countries as select * from '/home/learner/rosetta-dbt-studio-projects/us_flights/data/ourairports/countries.parquet';
create or replace table raw.regions as select * from '/home/learner/rosetta-dbt-studio-projects/us_flights/data/ourairports/regions.parquet';

create or replace table raw.aircraft_registry as select * from '/home/learner/rosetta-dbt-studio-projects/us_flights/data/faa/2026-11-30/aircraft_registry.parquet';
create or replace table raw.aircraft_models as select * from '/home/learner/rosetta-dbt-studio-projects/us_flights/data/faa/2026-11-30/aircraft_models.parquet';
create or replace table raw.aircraft_engines as select * from '/home/learner/rosetta-dbt-studio-projects/us_flights/data/faa/2026-11-30/aircraft_engines.parquet';

create or replace table raw.weather_daily as select * from '/home/learner/rosetta-dbt-studio-projects/us_flights/data/weather/weather_daily.parquet';

select table_name, estimated_size as row_count from duckdb_tables() where schema_name = 'raw' order by table_name;
