{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key='product_code',
    full_refresh=false
) }}

{% set source_query %}
    select product_code, product_name, category from {{ ref('stg_products') }}
{% endset %}

{{ keyed_dimension(source_query, 'product_key', ['product_code']) }}
