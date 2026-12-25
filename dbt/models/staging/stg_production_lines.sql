select
    cast(trim(line_code) as varchar(20)) as line_code,
    cast(trim(line_name) as nvarchar(100)) as line_name,
    cast(trim(facility) as nvarchar(100)) as facility
from {{ source('raw', 'production_lines') }}
