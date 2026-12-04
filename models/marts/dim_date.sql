-- one row per day of 2023 and 2024, with the federal holidays

{{ config(post_hook="create index if not exists dim_date_day_idx on {{ this }} (date_day)") }}

with recursive spine as (

    select cast('2023-01-01' as date) as date_day
    union all
    select cast(date_day + interval '1 day' as date)
    from spine
    where date_day < cast('2024-12-31' as date)

),

holidays as (

    select * from {{ ref('us_holidays') }}

)

select
    spine.date_day,
    extract(year from spine.date_day) as year,
    extract(month from spine.date_day) as month,
    extract(isodow from spine.date_day) as iso_day_of_week,
    extract(isodow from spine.date_day) in (6, 7) as is_weekend,
    holidays.holiday_name,
    holidays.holiday_name is not null as is_holiday

from spine
left join holidays
    on spine.date_day = holidays.holiday_date
