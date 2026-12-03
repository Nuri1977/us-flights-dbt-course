-- one row per airport in OurAirports, worldwide

with source as (

    select * from {{ source('raw', 'airports') }}

),

renamed as (

    select
        id as airport_id,
        ident as airport_ident,
        iata_code,
        icao_code,
        name as airport_name,
        type as airport_type,
        municipality as city,
        iso_region as region_code,
        iso_country as country_code,
        latitude_deg as latitude,
        longitude_deg as longitude,
        elevation_ft,
        scheduled_service as has_scheduled_service

    from source

)

select * from renamed
