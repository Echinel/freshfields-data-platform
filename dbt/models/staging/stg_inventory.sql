select
    snapshot_date, warehouse_code, material_code, batch_number,
    on_hand_qty, reserved_qty, quarantined_qty, _source_file, _loaded_at
from {{ ref('int_inventory_checked') }}
where reject_reason is null
  and copy_number = 1
