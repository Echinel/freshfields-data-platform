select
    cast(row_number() over (order by line_code) as int) as line_key,
    line_code, line_name, facility
from {{ ref('stg_production_lines') }}
