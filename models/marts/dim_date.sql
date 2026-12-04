-- one row per day of the calendar in vars.yml, with the federal holidays

{{ config(post_hook="create index if not exists dim_date_day_idx on {{ this }} (date_day)") }}

with spine as (

    -- every day from calendar_start up to, not including, calendar_end (vars.yml)
    {{ dbt_utils.date_spine(
        datepart="day",
        start_date="cast('" ~ var('calendar_start') ~ "' as date)",
        end_date="cast('" ~ var('calendar_end') ~ "' as date)"
    ) }}

),

days as (

    -- the macro returns a timestamp on DuckDB; a date dimension wants dates
    select cast(date_day as date) as date_day from spine

),

holidays as (

    select * from {{ ref('us_holidays') }}

)

select
    days.date_day,
    extract(year from days.date_day) as year,
    extract(month from days.date_day) as month,
    extract(isodow from days.date_day) as iso_day_of_week,
    extract(isodow from days.date_day) in (6, 7) as is_weekend,
    holidays.holiday_name,
    holidays.holiday_name is not null as is_holiday

from days
left join holidays
    on days.date_day = holidays.holiday_date
