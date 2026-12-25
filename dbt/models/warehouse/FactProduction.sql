select
    s.production_order_id, p.product_key, l.line_key,
    cast(convert(char(8), s.planned_start, 112) as int) as planned_start_date_key,
    cast(convert(char(8), s.planned_finish, 112) as int) as planned_finish_date_key,
    cast(convert(char(8), a.actual_finish, 112) as int) as actual_finish_date_key,
    s.planned_start, s.planned_finish, a.actual_finish,
    s.planned_qty, a.actual_qty,
    case when a.actual_finish is null then null
         when a.actual_finish <= s.planned_finish then 1 else 0 end as is_on_time
from {{ ref('stg_production_plan') }} as s
join {{ ref('DimProduct') }} as p on s.product_code = p.product_code
join {{ ref('DimProductionLine') }} as l on s.line_code = l.line_code
left join {{ ref('stg_production_actuals') }} as a
    on s.production_order_id = a.production_order_id
