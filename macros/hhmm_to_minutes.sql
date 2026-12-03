{#
    hhmm text, like '0945', to minutes after midnight: 585.
    '2400' becomes 1440, the end of the day. An empty value stays empty.
#}
{% macro hhmm_to_minutes(column_name) -%}
    cast(left("{{ column_name }}", 2) as integer) * 60
        + cast(right("{{ column_name }}", 2) as integer)
{%- endmacro %}
