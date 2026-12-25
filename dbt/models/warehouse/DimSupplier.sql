{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key='supplier_code',
    full_refresh=false
) }}

{% set source_query %}
    select supplier_code, supplier_name, lead_time_days from {{ ref('stg_suppliers') }}
{% endset %}

{{ keyed_dimension(source_query, 'supplier_key', ['supplier_code']) }}
