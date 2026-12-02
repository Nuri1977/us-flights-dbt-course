{% docs int_flights_enriched %}

One row per flight leg, US domestic flights from BTS, with:

- the **aircraft**: year built, manufacturer, model and seats, from the FAA register
- the **origin and destination airports**: name and coordinates, from OurAirports

Every flight is kept. When a tail number is not in the FAA register,
the aircraft columns are empty (about 7% of flights).

{% enddocs %}
