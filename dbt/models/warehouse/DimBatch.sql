{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key=['material_code', 'batch_number'],
    full_refresh=false
) }}

{% set source_query %}
    select b.material_code, b.batch_number, s.supplier_key, b.received_date, b.expiry_date
    from {{ ref('stg_batches') }} as b
    join {{ ref('DimSupplier') }} as s on b.supplier_code = s.supplier_code
{% endset %}

{{ keyed_dimension(source_query, 'batch_key', ['material_code', 'batch_number']) }}
