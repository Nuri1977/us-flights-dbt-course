-- one row per flight leg: the measures, the keys to every dimension, and the weather at departure

{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        event_time='flight_date',
        unique_key=['flight_date', 'carrier_code', 'flight_number', 'origin_airport'],
        on_schema_change='append_new_columns'
    )
}}

with flights as (

    select * from {{ ref('int_flights_enriched') }}

    {% if is_incremental() %}
    -- only the last few days already loaded (3 unless the environment says otherwise), and everything after them
    where flight_date >= (select max(flight_date) - interval '{{ env_var('DBT_FLIGHTS_LOOKBACK_DAYS', '3') }} days' from {{ this }})
    {% endif %}

),

weather as (

    select * from {{ ref('int_airport_weather_daily') }}

)

select
    -- one column that identifies the flight leg, built from the four that make it unique
    {{ dbt_utils.generate_surrogate_key([
        'flights.flight_date',
        'flights.carrier_code',
        'flights.flight_number',
        'flights.origin_airport'
    ]) }} as flight_key,

    -- keys to the dimensions
    flights.flight_date,
    flights.carrier_code,
    flights.origin_airport,
    flights.dest_airport,
    flights.tail_number,
    flights.flight_number,

    -- what happened
    flights.distance_miles,
    flights.dep_delay_min,
    flights.arr_delay_min,
    flights.is_cancelled,
    flights.cancellation_code,
    flights.is_diverted,
    flights.is_arr_delayed_15,
    flights.dep_delay_min - flights.arr_delay_min as minutes_made_up,
    flights.carrier_delay_min,
    flights.weather_delay_min,
    flights.nas_delay_min,
    flights.security_delay_min,
    flights.late_aircraft_delay_min,
    case
        when flights.is_cancelled or flights.is_diverted then 'did not arrive'
        when flights.arr_delay_min < 15 then 'on time'
        when flights.arr_delay_min < 60 then '15 to 59 min late'
        when flights.arr_delay_min < 180 then '1 to 3 hours late'
        else '3 hours or more late'
    end as delay_bucket,

    -- the aircraft
    flights.aircraft_seats,
    flights.flight_year - flights.aircraft_year_built as aircraft_age_years,

    -- the weather at the departure airport that day
    weather.rain_mm as origin_rain_mm,
    weather.snow_mm as origin_snow_mm,
    weather.max_temp_c as origin_max_temp_c,
    weather.avg_wind_ms as origin_avg_wind_ms

from flights
left join weather
    on flights.origin_airport = weather.airport_code
    and flights.flight_date = weather.weather_date
