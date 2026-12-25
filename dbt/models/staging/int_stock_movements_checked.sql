with typed as (
    select
        cast(trim(movement_id) as varchar(20))       as movement_id,
        try_convert(date, movement_date, 23)         as movement_date,
        cast(trim(warehouse_code) as varchar(20))    as warehouse_code,
        cast(trim(material_code) as varchar(20))     as material_code,
        cast(trim(batch_number) as varchar(20))      as batch_number,
        cast(trim(movement_type) as varchar(20))     as movement_type,
        try_convert(decimal(18,3), quantity)         as quantity,
        _source_file,
        _loaded_at
    from {{ source('raw', 'stock_movements') }}
),

numbered as (
    select *,
        row_number() over (partition by movement_id order by _loaded_at) as copy_number
    from typed
)

select
    n.*,
    case
        when n.movement_date is null then 'invalid date'
        when m.material_code is null then 'unknown material'
        when n.quantity is null then 'invalid quantity'
        when n.movement_type not in ('receipt', 'consumption', 'adjustment',
                                     'transfer_in', 'transfer_out', 'waste')
             then 'invalid movement type'
        when w.warehouse_code is null then 'unknown warehouse'
        when b.batch_number is null then 'unknown batch'
    end as reject_reason
from numbered as n
left join {{ ref('stg_raw_materials') }} as m
    on n.material_code = m.material_code
left join {{ ref('stg_warehouses') }} as w
    on n.warehouse_code = w.warehouse_code
left join {{ ref('stg_batches') }} as b
    on n.material_code = b.material_code and n.batch_number = b.batch_number
