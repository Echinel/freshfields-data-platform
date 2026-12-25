select 'FactInventorySnapshot' as fact_table
where (select count(*) from {{ ref('FactInventorySnapshot') }})
   <> (select count(*) from {{ ref('stg_inventory') }})
union all
select 'FactStockMovement' as fact_table
where (select count(*) from {{ ref('FactStockMovement') }})
   <> (select count(*) from {{ ref('stg_stock_movements') }})
union all
select 'FactProduction' as fact_table
where (select count(*) from {{ ref('FactProduction') }})
   <> (select count(*) from {{ ref('stg_production_plan') }})
union all
select 'FactMaterialConsumption' as fact_table
where (select count(*) from {{ ref('FactMaterialConsumption') }})
   <> (select count(*) from {{ ref('stg_material_consumption') }})
union all
select 'FactDemand' as fact_table
where (select count(*) from {{ ref('FactDemand') }})
   <> (select count(*) from {{ ref('stg_customer_demand') }})
union all
select 'FactPurchaseOrder' as fact_table
where (select count(*) from {{ ref('FactPurchaseOrder') }})
   <> (select count(*) from {{ ref('stg_purchase_orders') }})
