select
    cast(row_number() over (order by warehouse_code) as int) as warehouse_key,
    warehouse_code, warehouse_name, facility
from {{ ref('stg_warehouses') }}
