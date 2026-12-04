{#
    Our rule for schema names, replacing dbt's default:
    prod uses each folder's custom schema as it is (staging, intermediate, marts),
    every other target keeps everything in its own target schema.
#}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {{ generate_schema_name_for_env(custom_schema_name, node) }}
{%- endmacro %}
