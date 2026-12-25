select
    cast(trim(warehouse_code) as varchar(20)) as warehouse_code,
    cast(trim(warehouse_name) as nvarchar(100)) as warehouse_name,
    cast(trim(facility) as nvarchar(100)) as facility
from {{ source('raw', 'warehouses') }}
