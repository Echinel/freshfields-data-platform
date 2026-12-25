select
    s.movement_id, cast(convert(char(8), s.movement_date, 112) as int) as date_key,
    w.warehouse_key, m.material_key, b.batch_key, s.movement_type, s.quantity
from {{ ref('stg_stock_movements') }} as s
join {{ ref('DimWarehouse') }} as w on s.warehouse_code = w.warehouse_code
join {{ ref('DimRawMaterial') }} as m on s.material_code = m.material_code
join {{ ref('DimBatch') }} as b
    on s.material_code = b.material_code and s.batch_number = b.batch_number
