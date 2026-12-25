{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key='warehouse_code',
    full_refresh=false
) }}

{% set source_query %}
    select warehouse_code, warehouse_name, facility from {{ ref('stg_warehouses') }}
{% endset %}

{{ keyed_dimension(source_query, 'warehouse_key', ['warehouse_code']) }}
