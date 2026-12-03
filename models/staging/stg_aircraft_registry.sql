-- one row per aircraft in the FAA register

with source as (

    select * from {{ source('raw', 'aircraft_registry') }}

),

renamed as (

    select
        -- the register stores the number without the N in front
        'N' || n_number as tail_number,
        serial_number,
        mfr_mdl_code as aircraft_model_code,
        eng_mfr_mdl as engine_model_code,
        cast(year_mfr as integer) as year_built,
        type_registrant as registrant_type_code,
        status_code,
        cast(release_date as date) as release_date

    from source

)

select * from renamed
