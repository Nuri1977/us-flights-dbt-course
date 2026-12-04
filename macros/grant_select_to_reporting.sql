{#
    After every run on Postgres: the reporting role may read every schema the run built in.
    DuckDB has no roles, so there the hook returns no SQL at all.
#}
{% macro grant_select_to_reporting(schemas) -%}
    {%- if target.type == 'postgres' -%}
        {%- for schema in schemas %}
        grant usage on schema {{ schema }} to reporting;
        grant select on all tables in schema {{ schema }} to reporting;
        {%- endfor %}
    {%- endif -%}
{%- endmacro %}
