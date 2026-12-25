select
    s.production_order_id, cast(convert(char(8), s.consumption_date, 112) as int) as date_key,
    m.material_key, b.batch_key, l.line_key, s.consumed_qty, s.wasted_qty
from {{ ref('stg_material_consumption') }} as s
join {{ ref('DimRawMaterial') }} as m on s.material_code = m.material_code
join {{ ref('DimBatch') }} as b
    on s.material_code = b.material_code and s.batch_number = b.batch_number
join {{ ref('stg_production_plan') }} as o on s.production_order_id = o.production_order_id
join {{ ref('DimProductionLine') }} as l on o.line_code = l.line_code
