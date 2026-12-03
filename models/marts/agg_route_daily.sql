-- one row per route and day: flights, delays and cancellations between two airports

{{
    config(
        materialized='incremental',
        incremental_strategy='microbatch',
        event_time='flight_date',
        batch_size='month',
        begin='2023-01-01',
        lookback=1,
        unique_key=(['flight_date', 'origin_airport', 'dest_airport'] if target.type == 'postgres' else none),
        full_refresh=false
    )
}}

select
    flight_date,
    origin_airport,
    dest_airport,
    count(*) as flights,
    round(avg(dep_delay_min), 1) as avg_dep_delay_min,
    round(avg(arr_delay_min), 1) as avg_arr_delay_min,
    sum(case when is_cancelled then 1 else 0 end) as cancelled_flights

from {{ ref('fct_flights') }}
group by flight_date, origin_airport, dest_airport
