with typed as (
    select
        cast(trim(po_number) as varchar(20)) as po_number,
        try_convert(int, nullif(trim(po_line), '')) as po_line,
        cast(trim(supplier_code) as varchar(20)) as supplier_code,
        cast(trim(material_code) as varchar(20)) as material_code,
        cast(trim(warehouse_code) as varchar(20)) as warehouse_code,
        try_convert(date, nullif(trim(order_date), ''), 23) as order_date,
        try_convert(date, nullif(trim(due_date), ''), 23) as due_date,
        try_convert(decimal(18,3), ordered_qty) as ordered_qty,
        try_convert(decimal(18,3), received_qty) as received_qty,
        _source_file,
        _loaded_at
    from {{ source('raw', 'purchase_orders') }}
),

numbered as (
    select *,
        row_number() over (partition by po_number, po_line order by _loaded_at) as copy_number
    from typed
)

select
    n.*,
    case
        when n.order_date is null or n.due_date is null then 'invalid date'
        when n.ordered_qty is null or n.received_qty is null then 'invalid quantity'
        when n.ordered_qty < 0 or n.received_qty < 0 then 'negative quantity'
        when n.due_date < n.order_date then 'due before order date'
        when s.supplier_code is null then 'unknown supplier'
        when m.material_code is null then 'unknown material'
        when w.warehouse_code is null then 'unknown warehouse'
    end as reject_reason
from numbered as n
left join {{ ref('stg_suppliers') }} as s
    on n.supplier_code = s.supplier_code
left join {{ ref('stg_raw_materials') }} as m
    on n.material_code = m.material_code
left join {{ ref('stg_warehouses') }} as w
    on n.warehouse_code = w.warehouse_code
