-- A test passes when it returns no rows
select snapshot_date, warehouse_code, material_code, batch_number
from {{ ref('stg_inventory') }}
group by snapshot_date, warehouse_code, material_code, batch_number
having count(*) > 1
