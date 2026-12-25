{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key='line_code',
    full_refresh=false
) }}

{% set source_query %}
    select line_code, line_name, facility from {{ ref('stg_production_lines') }}
{% endset %}

{{ keyed_dimension(source_query, 'line_key', ['line_code']) }}
