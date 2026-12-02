-- a cancelled flight always has a cancellation code (A, B, C or D),
-- and a flight that was not cancelled never has one.
-- the test returns the rows that break the rule: zero rows means it passes.

select
    flight_date,
    carrier_code,
    flight_number,
    is_cancelled,
    cancellation_code

from {{ ref('stg_flights') }}

where (is_cancelled and cancellation_code is null)
   or (not is_cancelled and cancellation_code is not null)

