select
    cast(trim(material_code) as varchar(20)) as material_code,
    try_convert(date, nullif(trim(effective_date), ''), 23) as effective_date,
    try_convert(decimal(18,4), unit_cost) as unit_cost
from {{ source('raw', 'material_costs') }}
