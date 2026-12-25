select
    cast(trim(material_code) as varchar(20)) as material_code,
    cast(trim(batch_number) as varchar(20)) as batch_number,
    cast(trim(supplier_code) as varchar(20)) as supplier_code,
    try_convert(date, nullif(trim(received_date), ''), 23) as received_date,
    try_convert(date, nullif(trim(expiry_date), ''), 23) as expiry_date
from {{ source('raw', 'batches') }}
