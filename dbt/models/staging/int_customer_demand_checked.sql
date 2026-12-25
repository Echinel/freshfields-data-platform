with typed as (
    select
        cast(trim(product_code) as varchar(20)) as product_code,
        try_convert(date, nullif(trim(demand_date), ''), 23) as demand_date,
        cast(trim(demand_type) as varchar(20)) as demand_type,
        try_convert(date, nullif(trim(issued_date), ''), 23) as issued_date,
        try_convert(decimal(18,3), demand_qty) as demand_qty,
        _source_file,
        _loaded_at
    from {{ source('raw', 'customer_demand') }}
),

numbered as (
    select *,
        row_number() over (partition by product_code, demand_date, demand_type, issued_date order by _loaded_at) as copy_number
    from typed
)

select
    n.*,
    case
        when n.demand_date is null or n.issued_date is null then 'invalid date'
        when n.demand_qty is null or n.demand_qty < 0 then 'invalid quantity'
        when n.demand_type not in ('order', 'forecast') then 'invalid demand type'
        when p.product_code is null then 'unknown product'
    end as reject_reason
from numbered as n
left join {{ ref('stg_products') }} as p
    on n.product_code = p.product_code
