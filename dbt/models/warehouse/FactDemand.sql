select
    cast(convert(char(8), s.demand_date, 112) as int) as date_key, cast(convert(char(8), s.issued_date, 112) as int) as issued_date_key,
    p.product_key, s.demand_type, s.demand_qty
from {{ ref('stg_customer_demand') }} as s
join {{ ref('DimProduct') }} as p on s.product_code = p.product_code
