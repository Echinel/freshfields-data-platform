select
    s.po_number, s.po_line,
    cast(convert(char(8), s.order_date, 112) as int) as order_date_key, cast(convert(char(8), s.due_date, 112) as int) as due_date_key,
    u.supplier_key, m.material_key, w.warehouse_key,
    s.ordered_qty, s.received_qty,
    cast(case when s.ordered_qty > s.received_qty then s.ordered_qty - s.received_qty
         else 0 end as decimal(18,3)) as outstanding_qty
from {{ ref('stg_purchase_orders') }} as s
join {{ ref('DimSupplier') }} as u on s.supplier_code = u.supplier_code
join {{ ref('DimRawMaterial') }} as m on s.material_code = m.material_code
join {{ ref('DimWarehouse') }} as w on s.warehouse_code = w.warehouse_code
