-- One row per day, 2026 to 2028
with digits as (
    select n from (values (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) as v(n)
),
days as (
    select dateadd(day, a.n + 10 * b.n + 100 * c.n + 1000 * d.n, cast('2026-01-01' as date)) as full_date
    from digits a cross join digits b cross join digits c cross join digits d
)
select
    cast(convert(char(8), full_date, 112) as int) as date_key,
    full_date,
    datepart(isowk, full_date) as week_number,
    month(full_date) as month_number,
    datename(month, full_date) as month_name,
    datepart(quarter, full_date) as quarter_number,
    year(full_date) as year_number
from days
where full_date <= '2028-12-31'
