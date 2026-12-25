select
    product_code, demand_date, demand_type, issued_date, demand_qty, _source_file, _loaded_at
from {{ ref('int_customer_demand_checked') }}
where reject_reason is null
  and copy_number = 1
