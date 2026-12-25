select
    cast(row_number() over (order by supplier_code) as int) as supplier_key,
    supplier_code, supplier_name, lead_time_days
from {{ ref('stg_suppliers') }}
