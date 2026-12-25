{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key='material_code',
    full_refresh=false
) }}

{% set source_query %}
    select material_code, material_name, material_type, unit_of_measure from {{ ref('stg_raw_materials') }}
{% endset %}

{{ keyed_dimension(source_query, 'material_key', ['material_code']) }}
