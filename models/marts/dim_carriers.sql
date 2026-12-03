-- one row per airline: the carriers seed, as a dimension

select
    carrier_code,
    carrier_name,
    is_regional

from {{ ref('carriers') }}
