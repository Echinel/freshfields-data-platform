with typed as (
    select
        cast(trim(production_order_id) as varchar(20)) as production_order_id,
        cast(trim(product_code) as varchar(20)) as product_code,
        cast(trim(line_code) as varchar(20)) as line_code,
        try_convert(datetime2(0), nullif(trim(planned_start), ''), 120) as planned_start,
        try_convert(datetime2(0), nullif(trim(planned_finish), ''), 120) as planned_finish,
        try_convert(decimal(18,3), planned_qty) as planned_qty,
        _source_file,
        _loaded_at
    from {{ source('raw', 'production_plan') }}
),

numbered as (
    select *,
        row_number() over (partition by production_order_id order by _loaded_at) as copy_number
    from typed
)

select
    n.*,
    case
        when n.planned_start is null or n.planned_finish is null then 'invalid date'
        when n.planned_finish <= n.planned_start then 'finish not after start'
        when n.planned_qty is null or n.planned_qty <= 0 then 'invalid quantity'
        when p.product_code is null then 'unknown product'
        when l.line_code is null then 'unknown line'
    end as reject_reason
from numbered as n
left join {{ ref('stg_products') }} as p
    on n.product_code = p.product_code
left join {{ ref('stg_production_lines') }} as l
    on n.line_code = l.line_code
