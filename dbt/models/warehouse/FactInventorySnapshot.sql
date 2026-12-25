{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key='date_key'
) }}

with stock as (
    select
        cast(convert(char(8), s.snapshot_date, 112) as int) as date_key,
        w.warehouse_key, m.material_key, b.batch_key,
        s.on_hand_qty, s.reserved_qty, s.quarantined_qty,
        cast(case when b.expiry_date < s.snapshot_date then 0
             else s.on_hand_qty - s.reserved_qty - s.quarantined_qty
             end as decimal(18,3)) as available_qty,
        c.unit_cost,
        case
            when b.expiry_date is null then 'No Expiry'
            when b.expiry_date < s.snapshot_date then 'Expired'
            when datediff(day, s.snapshot_date, b.expiry_date) <= 7 then 'Critical'
            when datediff(day, s.snapshot_date, b.expiry_date) <= 30 then 'Warning'
            else 'Healthy'
        end as expiry_category
    from {{ ref('stg_inventory') }} as s
    join {{ ref('DimWarehouse') }} as w on s.warehouse_code = w.warehouse_code
    join {{ ref('DimRawMaterial') }} as m on s.material_code = m.material_code
    join {{ ref('DimBatch') }} as b
    on s.material_code = b.material_code and s.batch_number = b.batch_number
    outer apply (
        select top 1 unit_cost
        from {{ ref('stg_material_costs') }} as mc
        where mc.material_code = s.material_code and mc.effective_date <= s.snapshot_date
        order by mc.effective_date desc
    ) as c 
    {% if is_incremental() %}
    -- Reload the last few days to pick up late or corrected records
    where s.snapshot_date >= (
        select coalesce(dateadd(day, -{{ var('lookback_days', 3) }},
               convert(date, cast(max(date_key) as char(8)), 112)), '1900-01-01')
        from {{ this }}
    )
    {% endif %}
)

select *, cast(available_qty * unit_cost as decimal(18,4)) as inventory_value
from stock
