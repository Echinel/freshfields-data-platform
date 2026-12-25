select p.product_key, m.material_key, b.quantity_per_unit
from {{ ref('stg_bill_of_materials') }} as b
join {{ ref('DimProduct') }} as p on b.product_code = p.product_code
join {{ ref('DimRawMaterial') }} as m on b.material_code = m.material_code
