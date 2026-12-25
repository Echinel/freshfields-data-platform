with typed as (
    select
        cast(trim(production_order_id) as varchar(20)) as production_order_id,
        try_convert(decimal(18,3), actual_qty) as actual_qty,
        try_convert(datetime2(0), nullif(trim(actual_finish), ''), 120) as actual_finish,
        _source_file,
        _loaded_at
    from {{ source('raw', 'production_actuals') }}
),

numbered as (
    select *,
        row_number() over (partition by production_order_id order by _loaded_at) as copy_number
    from typed
)

select
    n.*,
    case
        when n.actual_qty is null or n.actual_qty < 0 then 'invalid quantity'
        when o.production_order_id is null then 'unknown production order'
    end as reject_reason
from numbered as n
left join {{ ref('stg_production_plan') }} as o
    on n.production_order_id = o.production_order_id
