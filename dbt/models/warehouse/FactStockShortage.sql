{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key='run_date_key',
    full_refresh=false
) }}

-- The run date is the latest stock snapshot
with run as (
    select max(date_key) as run_date_key from {{ ref('FactInventorySnapshot') }}
),
horizon as (
    select run_date_key,
        cast(convert(char(8), dateadd(day, 14, convert(date, cast(run_date_key as char(8)), 112)), 112) as int) as end_date_key
    from run
),
stock as (
    select f.warehouse_key, f.material_key, sum(f.available_qty) as available_qty
    from {{ ref('FactInventorySnapshot') }} as f
    join run on f.date_key = run.run_date_key
    group by f.warehouse_key, f.material_key
),
requirement as (
    select
        h.run_date_key, o.production_order_id, o.planned_start,
        o.planned_start_date_key as required_date_key,
        o.line_key, w.warehouse_key, b.material_key,
        cast(o.planned_qty * b.quantity_per_unit as decimal(18,3)) as required_qty
    from {{ ref('FactProduction') }} as o
    join horizon as h
        on o.planned_start_date_key > h.run_date_key
       and o.planned_start_date_key <= h.end_date_key
    join {{ ref('DimProductionLine') }} as l on o.line_key = l.line_key
    join {{ ref('DimWarehouse') }} as w on l.facility = w.facility
    join {{ ref('BridgeBillOfMaterials') }} as b on o.product_key = b.product_key
),
running as (
    select *,
        sum(required_qty) over (
            partition by warehouse_key, material_key
            order by planned_start, production_order_id
            rows unbounded preceding
        ) as cumulative_required_qty
    from requirement
),
balance as (
    select
        r.run_date_key, r.required_date_key, r.production_order_id,
        r.line_key, r.warehouse_key, r.material_key, r.required_qty,
        coalesce(s.available_qty, 0) as available_qty,
        coalesce(p.receipts_qty, 0) as expected_receipts_qty,
        cast(coalesce(s.available_qty, 0) + coalesce(p.receipts_qty, 0)
             - r.cumulative_required_qty as decimal(18,3)) as balance_after_order
    from running as r
    left join stock as s
        on r.warehouse_key = s.warehouse_key and r.material_key = s.material_key
    outer apply (
        select sum(po.outstanding_qty) as receipts_qty
        from {{ ref('FactPurchaseOrder') }} as po
        where po.warehouse_key = r.warehouse_key
          and po.material_key = r.material_key
          and po.due_date_key between r.run_date_key and r.required_date_key
    ) as p
)

select *,
    case when balance_after_order < 0 then -balance_after_order else 0 end as shortage_qty,
    case when balance_after_order < 0 then 1 else 0 end as is_shortage
from balance
