{% macro dpd_bucket(column_name) -%}
    case
        when {{ column_name }} <= 0 then '00_current'
        when {{ column_name }} <= 15 then '01_1_15'
        when {{ column_name }} <= 30 then '02_16_30'
        when {{ column_name }} <= 90 then '03_31_90'
        else '04_90_plus'
    end
{%- endmacro %}
