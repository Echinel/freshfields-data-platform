{{ config(materialized='table') }}

select *
from {{ ref('int_production_actuals_checked') }}
where reject_reason is not null
  and copy_number = 1
