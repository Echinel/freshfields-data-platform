select
    cast(trim(product_code) as varchar(20)) as product_code,
    cast(trim(material_code) as varchar(20)) as material_code,
    try_convert(decimal(18,6), quantity_per_unit) as quantity_per_unit
from {{ source('raw', 'bill_of_materials') }}
