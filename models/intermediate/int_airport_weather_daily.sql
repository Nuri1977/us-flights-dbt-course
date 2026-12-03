-- one row per airport and day: the weather at its NOAA station, in everyday units

{{ config(materialized='ephemeral') }}

with stations as (

    select * from {{ ref('airport_stations') }}

),

observations as (

    select
        station_id,
        obs_date,
        "ELEMENT" as element,
        cast("DATA_VALUE" as integer) as value
    from {{ source('raw', 'weather_daily') }}
    where "ELEMENT" in ('PRCP', 'SNOW', 'TMAX', 'AWND')

),

pivoted as (

    select
        station_id,
        obs_date,
        max(case when element = 'PRCP' then value end) / 10.0 as rain_mm,
        max(case when element = 'SNOW' then value end) as snow_mm,
        max(case when element = 'TMAX' then value end) / 10.0 as max_temp_c,
        max(case when element = 'AWND' then value end) / 10.0 as avg_wind_ms
    from observations
    group by station_id, obs_date

)

select
    stations.airport_code,
    pivoted.obs_date as weather_date,
    pivoted.rain_mm,
    pivoted.snow_mm,
    pivoted.max_temp_c,
    pivoted.avg_wind_ms

from pivoted
inner join stations
    on pivoted.station_id = stations.station_id
