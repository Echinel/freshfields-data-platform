select
    movement_id, movement_date, warehouse_code, material_code,
    batch_number, movement_type, quantity, _source_file, _loaded_at
from {{ ref('int_stock_movements_checked') }}
where reject_reason is null
  and copy_number = 1
