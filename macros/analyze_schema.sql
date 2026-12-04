{#
    dbt run-operation analyze_schema: refresh the planner statistics of every table in our schema.
#}
{% macro analyze_schema() %}
    {% set tables_query %}
        select table_name
        from information_schema.tables
        where table_schema = '{{ target.schema }}'
          and table_type = 'BASE TABLE'
        order by table_name
    {% endset %}
    {% set tables = run_query(tables_query).columns[0].values() %}
    {% for table_name in tables %}
        {% do run_query('analyze ' ~ target.schema ~ '.' ~ table_name) %}
        {{ log('analyzed ' ~ target.schema ~ '.' ~ table_name, info=True) }}
    {% endfor %}
    {{ log(tables | length ~ ' tables analyzed on ' ~ target.name, info=True) }}
{% endmacro %}
