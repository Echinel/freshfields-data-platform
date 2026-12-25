select
    cast(row_number() over (order by b.material_code, b.batch_number) as int) as batch_key,
    b.material_code, b.batch_number, s.supplier_key, b.received_date, b.expiry_date
from {{ ref('stg_batches') }} as b
join {{ ref('DimSupplier') }} as s on b.supplier_code = s.supplier_code
