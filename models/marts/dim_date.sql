-- one row per day of 2023 and 2024, with the federal holidays

{{ config(post_hook="create index if not exists dim_date_day_idx on {{ this }} (date_day)") }}

with spine as (

    -- every day from the first of January 2023 up to, not including, 2025
    {{ dbt_utils.date_spine(
        datepart="day",
        start_date="cast('2023-01-01' as date)",
        end_date="cast('2025-01-01' as date)"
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
