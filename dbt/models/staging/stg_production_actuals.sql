select
    production_order_id, actual_qty, actual_finish, _source_file, _loaded_at
from {{ ref('int_production_actuals_checked') }}
where reject_reason is null
  and copy_number = 1
