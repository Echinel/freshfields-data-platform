{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key='date_key'
) }}

select
    s.production_order_id, cast(convert(char(8), s.consumption_date, 112) as int) as date_key,
    m.material_key, b.batch_key, l.line_key, s.consumed_qty, s.wasted_qty
from {{ ref('stg_material_consumption') }} as s
join {{ ref('DimRawMaterial') }} as m on s.material_code = m.material_code
join {{ ref('DimBatch') }} as b
    on s.material_code = b.material_code and s.batch_number = b.batch_number
join {{ ref('stg_production_plan') }} as o on s.production_order_id = o.production_order_id
join {{ ref('DimProductionLine') }} as l on o.line_code = l.line_code
    {% if is_incremental() %}
    -- Reload the last few days to pick up late or corrected records
    where s.consumption_date >= (
        select coalesce(dateadd(day, -{{ var('lookback_days', 3) }},
               convert(date, cast(max(date_key) as char(8)), 112)), '1900-01-01')
        from {{ this }}
    )
    {% endif %}
