-- Convert types, number duplicate keys and give every bad row a reason
with typed as (
    select
        try_convert(date, snapshot_date, 23)               as snapshot_date,
        cast(trim(warehouse_code) as varchar(20))          as warehouse_code,
        cast(trim(material_code) as varchar(20))           as material_code,
        cast(trim(batch_number) as varchar(20))            as batch_number,
        try_convert(decimal(18,3), on_hand_qty)            as on_hand_qty,
        try_convert(decimal(18,3), reserved_qty)           as reserved_qty,
        try_convert(decimal(18,3), quarantined_qty)        as quarantined_qty,
        snapshot_date                                      as raw_snapshot_date,
        _source_file,
        _loaded_at
    from {{ source('raw', 'inventory') }}
),

numbered as (
    select *,
        row_number() over (
            partition by raw_snapshot_date, warehouse_code, material_code, batch_number
            order by _loaded_at
        ) as copy_number
    from typed
)

select
    n.*,
    case
        when n.snapshot_date is null then 'invalid date'
        when m.material_code is null then 'unknown material'
        when n.on_hand_qty is null or n.reserved_qty is null
             or n.quarantined_qty is null then 'invalid quantity'
        when n.on_hand_qty < 0 or n.reserved_qty < 0
             or n.quarantined_qty < 0 then 'negative quantity'
        when n.reserved_qty + n.quarantined_qty > n.on_hand_qty
             then 'reserved and quarantined exceed on hand'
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
