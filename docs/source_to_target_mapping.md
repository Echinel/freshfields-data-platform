# FreshFields Source-to-Target Mapping and Data Dictionary

## Conventions

- **Flow:** CSV file → `raw.<name>` → `staging.stg_<name>` → `warehouse` tables.
- **Raw:** every column is stored as `NVARCHAR` text, unchanged, plus `_source_file` and `_loaded_at`.
- **Staging:** converts to the types below, applies the rules and removes duplicates on the key.
- **Rejects:** rows that fail a rule are quarantined with a reason.
- **Types:** code = `VARCHAR(20)`, name = `NVARCHAR(100)`, qty = `DECIMAL(18,3)`, money = `DECIMAL(18,4)`, datetime = `DATETIME2(0)`.
- **Defaults:** columns are required unless marked optional. Quantities are zero or more unless stated, in the material's own unit of measure.

## Reference data

| File | Column | Type | Rule | Target |
| --- | --- | --- | --- | --- |
| products | product_code | code | Key | DimProduct |
| products | product_name, category | name | | DimProduct |
| raw_materials | material_code | code | Key | DimRawMaterial |
| raw_materials | material_name, material_type | name | Type: ingredient or packaging | DimRawMaterial |
| raw_materials | unit_of_measure | code | kg, litre or each | DimRawMaterial |
| suppliers | supplier_code | code | Key | DimSupplier |
| suppliers | supplier_name | name | | DimSupplier |
| suppliers | lead_time_days | INT | Zero or more | DimSupplier |
| warehouses | warehouse_code | code | Key | DimWarehouse |
| warehouses | warehouse_name, facility | name | One warehouse per facility | DimWarehouse |
| production_lines | line_code | code | Key | DimProductionLine |
| production_lines | line_name, facility | name | Facility has a warehouse | DimProductionLine |
| bill_of_materials | product_code, material_code | code | Key; both exist | BridgeBillOfMaterials |
| bill_of_materials | quantity_per_unit | DECIMAL(18,6) | Above zero | BridgeBillOfMaterials |
| material_costs | material_code, effective_date | code, DATE | Key | Snapshot unit cost |
| material_costs | unit_cost | money | Above zero | Snapshot unit cost |
| batches | material_code, batch_number | code | Key | DimBatch |
| batches | supplier_code | code | Supplier exists | DimBatch |
| batches | received_date | DATE | | DimBatch |
| batches | expiry_date | DATE | Optional; on or after received date | DimBatch |

## Transaction data

| File | Column | Type | Rule | Target |
| --- | --- | --- | --- | --- |
| inventory | snapshot_date, warehouse_code, material_code, batch_number | DATE, code | Key; codes exist | FactInventorySnapshot |
| inventory | on_hand_qty, reserved_qty, quarantined_qty | qty | Reserved + quarantined not above on-hand | FactInventorySnapshot |
| stock_movements | movement_id | code | Key | FactStockMovement |
| stock_movements | movement_date | DATE | | FactStockMovement |
| stock_movements | warehouse_code, material_code, batch_number | code | Codes exist | FactStockMovement |
| stock_movements | movement_type | code | receipt, consumption, adjustment, transfer_in, transfer_out, waste | FactStockMovement |
| stock_movements | quantity | qty | Signed: positive adds stock | FactStockMovement |
| purchase_orders | po_number, po_line | code, INT | Key | FactPurchaseOrder |
| purchase_orders | supplier_code, material_code, warehouse_code | code | Codes exist | FactPurchaseOrder |
| purchase_orders | order_date, due_date | DATE | Due on or after order | FactPurchaseOrder |
| purchase_orders | ordered_qty, received_qty | qty | | FactPurchaseOrder |
| production_plan | production_order_id | code | Key | FactProduction |
| production_plan | product_code, line_code | code | Codes exist | FactProduction |
| production_plan | planned_start, planned_finish | datetime | Finish after start | FactProduction |
| production_plan | planned_qty | qty | Above zero | FactProduction |
| production_actuals | production_order_id | code | Key; order exists | FactProduction |
| production_actuals | actual_qty | qty | | FactProduction |
| production_actuals | actual_finish | datetime | Optional until complete | FactProduction |
| material_consumption | production_order_id, material_code, batch_number | code | Key; all exist | FactMaterialConsumption |
| material_consumption | consumption_date | DATE | | FactMaterialConsumption |
| material_consumption | consumed_qty, wasted_qty | qty | | FactMaterialConsumption |
| customer_demand | product_code, demand_date, demand_type, issued_date | code, DATE | Key; type is order or forecast | FactDemand |
| customer_demand | demand_qty | qty | | FactDemand |

## Calculated columns

| Column | Calculation |
| --- | --- |
| available_qty | 0 if expired; otherwise on-hand − reserved − quarantined |
| unit_cost | Latest cost effective on or before the snapshot date |
| inventory_value | available_qty × unit_cost |
| expiry_category | No Expiry if blank; Expired if before snapshot date; Critical 0–7 days; Warning 8–30; Healthy over 30 |
| required_qty | planned_qty × quantity_per_unit |
| expected_receipts_qty | Ordered − received (never below 0) on purchase orders due from the run date to the order's planned start |
| balance_after_order | Available at run date + expected receipts − running total of required_qty |
| shortage_qty | Amount the balance is below zero, otherwise 0. It is cumulative, so do not sum it across orders |

`FactStockShortage` has no source file. It covers orders starting in the next 14 days, by material and warehouse, in planned start order (then order ID). `DimDate` is generated.

## Known limitations

- A batch that is valid on the run date but expires before an order starts still counts as available.
- Overdue purchase orders are not counted as expected receipts.
