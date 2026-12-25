select
    production_order_id, product_code, line_code, planned_start, planned_finish, planned_qty, _source_file, _loaded_at
from {{ ref('int_production_plan_checked') }}
where reject_reason is null
  and copy_number = 1
