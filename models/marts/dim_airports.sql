-- one row per airport that appears in our flights, with its weather station

{{ config(post_hook="create index if not exists dim_airports_code_idx on {{ this }} (airport_code)") }}

with flight_airports as (

    select origin_airport as airport_code from {{ ref('stg_flights') }}
    union
    select dest_airport from {{ ref('stg_flights') }}

),

airports as (

    select * from {{ ref('stg_airports') }}
    where iata_code is not null

),

stations as (

    select * from {{ ref('airport_stations') }}

)

select
    flight_airports.airport_code,
    airports.airport_name,
    airports.city,
    airports.region_code,
    airports.latitude,
    airports.longitude,
    airports.elevation_ft,
    stations.station_id,
    stations.station_id is not null as has_weather

from flight_airports
left join airports
    on flight_airports.airport_code = airports.iata_code
left join stations
    on flight_airports.airport_code = stations.airport_code
