-- one row per aircraft make and model in the FAA reference file

with source as (

    select * from {{ source('raw', 'aircraft_models') }}

),

renamed as (

    select
        code as aircraft_model_code,
        mfr as manufacturer,
        model as model_name,
        type_acft as aircraft_type_code,
        cast(no_eng as integer) as engine_count,
        cast(no_seats as integer) as seat_count

    from source

)

select * from renamed
