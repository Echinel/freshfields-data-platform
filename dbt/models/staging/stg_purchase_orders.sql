select
    po_number, po_line, supplier_code, material_code, warehouse_code, order_date, due_date, ordered_qty, received_qty, _source_file, _loaded_at
from {{ ref('int_purchase_orders_checked') }}
where reject_reason is null
  and copy_number = 1
