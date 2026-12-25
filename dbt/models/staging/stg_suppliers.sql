select
    cast(trim(supplier_code) as varchar(20)) as supplier_code,
    cast(trim(supplier_name) as nvarchar(100)) as supplier_name,
    try_convert(int, nullif(trim(lead_time_days), '')) as lead_time_days
from {{ source('raw', 'suppliers') }}
