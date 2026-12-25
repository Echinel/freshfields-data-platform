select
    cast(trim(product_code) as varchar(20)) as product_code,
    cast(trim(product_name) as nvarchar(100)) as product_name,
    cast(trim(category) as nvarchar(100)) as category
from {{ source('raw', 'products') }}
