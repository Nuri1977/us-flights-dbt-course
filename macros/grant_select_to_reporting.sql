{#
    After every run on Postgres: the reporting role may read everything in our schema.
    DuckDB has no roles, so there the hook returns no SQL at all.
#}
{% macro grant_select_to_reporting() -%}
    {%- if target.type == 'postgres' -%}
        grant usage on schema {{ target.schema }} to reporting;
        grant select on all tables in schema {{ target.schema }} to reporting;
    {%- endif -%}
{%- endmacro %}
