-- one row per flight leg: 109 raw columns in, the 40 we need out

with source as (

    select * from raw.flights

),

renamed as (

    select
        -- when
        "FlightDate" as flight_date,
        "Year" as flight_year,
        "Month" as flight_month,
        "DayOfWeek" as day_of_week,

        -- who
        "Reporting_Airline" as carrier_code,
        "Flight_Number_Reporting_Airline" as flight_number,
        "Tail_Number" as tail_number,

        -- where
        "OriginAirportID" as origin_airport_id,
        "Origin" as origin_airport,
        "OriginCityName" as origin_city,
        "OriginState" as origin_state,
        "DestAirportID" as dest_airport_id,
        "Dest" as dest_airport,
        "DestCityName" as dest_city,
        "DestState" as dest_state,
        "Distance" as distance_miles,

        -- times: hhmm text to minutes after midnight (2400 = 1440, the end of the day)
        "DepTimeBlk" as sched_dep_hour_block,
        cast(left("CRSDepTime", 2) as integer) * 60 + cast(right("CRSDepTime", 2) as integer) as sched_dep_minutes,
        cast(left("DepTime", 2) as integer) * 60 + cast(right("DepTime", 2) as integer) as dep_minutes,
        cast(left("WheelsOff", 2) as integer) * 60 + cast(right("WheelsOff", 2) as integer) as wheels_off_minutes,
        cast(left("WheelsOn", 2) as integer) * 60 + cast(right("WheelsOn", 2) as integer) as wheels_on_minutes,
        cast(left("CRSArrTime", 2) as integer) * 60 + cast(right("CRSArrTime", 2) as integer) as sched_arr_minutes,
        cast(left("ArrTime", 2) as integer) * 60 + cast(right("ArrTime", 2) as integer) as arr_minutes,

        -- delays and durations in minutes
        "DepDelay" as dep_delay_min,
        "ArrDelay" as arr_delay_min,
        "TaxiOut" as taxi_out_min,
        "TaxiIn" as taxi_in_min,
        "CRSElapsedTime" as sched_elapsed_min,
        "ActualElapsedTime" as actual_elapsed_min,
        "AirTime" as air_time_min,

        -- delay causes, filled only when 15+ minutes late
        "CarrierDelay" as carrier_delay_min,
        "WeatherDelay" as weather_delay_min,
        "NASDelay" as nas_delay_min,
        "SecurityDelay" as security_delay_min,
        "LateAircraftDelay" as late_aircraft_delay_min,

        -- outcome flags
        "Cancelled" = 1 as is_cancelled,
        "CancellationCode" as cancellation_code,
        "Diverted" = 1 as is_diverted,
        "DepDel15" = 1 as is_dep_delayed_15,
        "ArrDel15" = 1 as is_arr_delayed_15


    from source

)

select * from renamed
