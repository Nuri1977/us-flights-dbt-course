-- one row per airline and month: the share on time, the share cancelled and the average delay

with flights as (

    select * from {{ ref('fct_flights') }}

),

carriers as (

    select * from {{ ref('dim_carriers', v=2) }}

)

select
    carriers.carrier_name,
    date_trunc('month', flights.flight_date) as flight_month,
    count(*) as flights,
    -- on time: it arrived, less than on_time_threshold_min minutes late (vars.yml)
    round(100.0 * avg(case
        when not flights.is_cancelled
            and not flights.is_diverted
            and flights.arr_delay_min < {{ var('on_time_threshold_min') }}
        then 1 else 0 end), 1) as pct_on_time,
    round(100.0 * avg(case when flights.is_cancelled then 1 else 0 end), 2) as pct_cancelled,
    round(avg(flights.arr_delay_min), 1) as avg_arr_delay_min,
    round(avg(flights.dep_delay_min), 1) as avg_dep_delay_min

from flights
inner join carriers
    on flights.carrier_code = carriers.carrier_code
group by carriers.carrier_name, date_trunc('month', flights.flight_date)
