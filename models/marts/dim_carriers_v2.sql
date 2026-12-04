-- one row per airline, version 2: carrier_type replaces the is_regional flag

select
    carrier_code,
    carrier_name,
    case when is_regional then 'regional' else 'mainline' end as carrier_type

from {{ ref('carriers') }}
