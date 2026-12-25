with typed as (
    select
        cast(trim(production_order_id) as varchar(20)) as production_order_id,
        cast(trim(material_code) as varchar(20)) as material_code,
        cast(trim(batch_number) as varchar(20)) as batch_number,
        try_convert(date, nullif(trim(consumption_date), ''), 23) as consumption_date,
        try_convert(decimal(18,3), consumed_qty) as consumed_qty,
        try_convert(decimal(18,3), wasted_qty) as wasted_qty,
        _source_file,
        _loaded_at
    from {{ source('raw', 'material_consumption') }}
),

numbered as (
    select *,
        row_number() over (partition by production_order_id, material_code, batch_number order by _loaded_at) as copy_number
    from typed
)

select
    n.*,
    case
        when n.consumption_date is null then 'invalid date'
        when n.consumed_qty is null or n.wasted_qty is null then 'invalid quantity'
        when n.consumed_qty < 0 or n.wasted_qty < 0 then 'negative quantity'
        when o.production_order_id is null then 'unknown production order'
        when m.material_code is null then 'unknown material'
        when b.batch_number is null then 'unknown batch'
    end as reject_reason
from numbered as n
left join {{ ref('stg_production_plan') }} as o
    on n.production_order_id = o.production_order_id
left join {{ ref('stg_raw_materials') }} as m
    on n.material_code = m.material_code
left join {{ ref('stg_batches') }} as b
    on n.material_code = b.material_code and n.batch_number = b.batch_number
