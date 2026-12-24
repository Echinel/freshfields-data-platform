select
    cast(trim(material_code) as varchar(20))    as material_code,
    cast(trim(material_name) as nvarchar(100))  as material_name,
    cast(trim(material_type) as varchar(20))    as material_type,
    cast(trim(unit_of_measure) as varchar(10))  as unit_of_measure
from {{ source('raw', 'raw_materials') }}
