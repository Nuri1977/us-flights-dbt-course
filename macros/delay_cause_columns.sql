{#
    The five delay causes: quoted raw name in, clean name out.
#}
{% macro delay_cause_columns() -%}
    {%- set causes = {
        'CarrierDelay': 'carrier',
        'WeatherDelay': 'weather',
        'NASDelay': 'nas',
        'SecurityDelay': 'security',
        'LateAircraftDelay': 'late_aircraft'
    } -%}
    {%- for raw_name, name in causes.items() %}
        "{{ raw_name }}" as {{ name }}_delay_min,
    {%- endfor %}
{%- endmacro %}
