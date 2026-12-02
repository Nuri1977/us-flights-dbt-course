-- one row per flight leg, with its aircraft and its two airports

with flights as (

    select * from {{ ref('stg_flights') }}

),

aircraft as (

    select * from {{ ref('stg_aircraft_registry') }}

),

aircraft_models as (

    select * from {{ ref('stg_aircraft_models') }}

),

airports as (

    select * from {{ ref('stg_airports') }}
    where iata_code is not null

),

joined as (

    select
        flights.*,
        aircraft.year_built as aircraft_year_built,
        aircraft_models.manufacturer as aircraft_manufacturer,
        aircraft_models.model_name as aircraft_model,
        aircraft_models.seat_count as aircraft_seats,
        origin.airport_name as origin_airport_name,
        origin.latitude as origin_latitude,
        origin.longitude as origin_longitude,
        dest.airport_name as dest_airport_name,
        dest.latitude as dest_latitude,
        dest.longitude as dest_longitude

    from flights
    left join aircraft
        on flights.tail_number = aircraft.tail_number
    left join aircraft_models
        on aircraft.aircraft_model_code = aircraft_models.aircraft_model_code
    left join airports as origin
        on flights.origin_airport = origin.iata_code
    left join airports as dest
        on flights.dest_airport = dest.iata_code

)

select * from joined
