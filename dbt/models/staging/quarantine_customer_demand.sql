{{ config(materialized='table') }}

select *
from {{ ref('int_customer_demand_checked') }}
where reject_reason is not null
  and copy_number = 1
