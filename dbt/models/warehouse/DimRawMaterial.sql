select
    cast(row_number() over (order by material_code) as int) as material_key,
    material_code, material_name, material_type, unit_of_measure
from {{ ref('stg_raw_materials') }}
