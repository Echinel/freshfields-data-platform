select
    production_order_id, material_code, batch_number, consumption_date, consumed_qty, wasted_qty, _source_file, _loaded_at
from {{ ref('int_material_consumption_checked') }}
where reject_reason is null
  and copy_number = 1
