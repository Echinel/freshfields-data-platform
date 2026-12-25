select
    cast(row_number() over (order by product_code) as int) as product_key,
    product_code, product_name, category
from {{ ref('stg_products') }}
