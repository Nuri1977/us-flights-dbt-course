-- does rain delay flights? departures from our 50 airports, grouped by the rain that fell there that day

with stations as (

    select * from {{ ref('airport_stations') }}

),

rain as (

    select
        station_id,
        obs_date,
        cast("DATA_VALUE" as integer) / 10.0 as rain_mm
    from {{ source('raw', 'weather_daily') }}
    where "ELEMENT" = 'PRCP'

),

departures as (

    select * from {{ ref('stg_flights') }}

),

joined as (

    select
        case
            when rain.rain_mm = 0 then '1 dry'
            when rain.rain_mm < 5 then '2 light, under 5 mm'
            when rain.rain_mm < 20 then '3 moderate, 5 to 20 mm'
            else '4 heavy, 20 mm or more'
        end as rain_band,
        departures.dep_delay_min,
        departures.is_dep_delayed_15,
        departures.is_cancelled

    from departures
    inner join stations
        on departures.origin_airport = stations.airport_code
    inner join rain
        on stations.station_id = rain.station_id
        and departures.flight_date = rain.obs_date

)

select
    rain_band,
    count(*) as departures,
    round(avg(dep_delay_min), 1) as avg_dep_delay_min,
    round(100.0 * avg(case when is_dep_delayed_15 then 1 else 0 end), 1) as pct_delayed_15,
    round(100.0 * avg(case when is_cancelled then 1 else 0 end), 2) as pct_cancelled
from joined
group by rain_band
order by rain_band
