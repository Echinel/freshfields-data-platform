# FreshFields Data Model

## Approach

A star schema (strictly, several star schemas sharing dimensions). **Facts** record measurable events or states. **Dimensions** describe them. The **grain** states what one fact row represents, and is decided before any columns.

## Fact tables

| Table | One row represents | Main measures |
| --- | --- | --- |
| FactInventorySnapshot | A material batch in a warehouse on one date | On-hand, reserved, quarantined, available, unit cost, value |
| FactStockMovement | One stock movement transaction | Quantity |
| FactProduction | One production order (one product on one line) | Planned quantity, actual quantity |
| FactMaterialConsumption | A material batch used by one production order | Consumed quantity, wasted quantity |
| FactDemand | A product's demand for one date, by type (order or forecast) and date issued | Demand quantity |
| FactPurchaseOrder | One purchase order line | Ordered quantity, received quantity |
| FactStockShortage | A material needed by one production order, as calculated on one run date | Required, expected receipts, balance after order, shortage quantity |

## Dimensions

| Table | Business key | Main attributes |
| --- | --- | --- |
| DimDate | Date | Week, month, quarter, year |
| DimProduct | Product code | Name, category |
| DimRawMaterial | Material code | Name, type, unit of measure |
| DimSupplier | Supplier code | Name, lead time |
| DimWarehouse | Warehouse code | Name, facility |
| DimBatch | Material code and batch number | Supplier, received date, expiry date |
| DimProductionLine | Line code | Name, facility |

**BridgeBillOfMaterials** links products to materials: one row per product and material, with the quantity needed per finished unit.

## Relationships

```mermaid
erDiagram
    DimDate ||--o{ FactInventorySnapshot : snapshot_date
    DimRawMaterial ||--o{ FactInventorySnapshot : material
    DimBatch ||--o{ FactInventorySnapshot : batch
    DimWarehouse ||--o{ FactInventorySnapshot : warehouse

    DimDate ||--o{ FactStockMovement : movement_date
    DimRawMaterial ||--o{ FactStockMovement : material
    DimBatch ||--o{ FactStockMovement : batch
    DimWarehouse ||--o{ FactStockMovement : warehouse

    DimDate ||--o{ FactProduction : planned_and_actual_dates
    DimProduct ||--o{ FactProduction : product
    DimProductionLine ||--o{ FactProduction : line

    DimDate ||--o{ FactMaterialConsumption : consumption_date
    DimRawMaterial ||--o{ FactMaterialConsumption : material
    DimBatch ||--o{ FactMaterialConsumption : batch
    DimProductionLine ||--o{ FactMaterialConsumption : line

    DimDate ||--o{ FactDemand : demand_date
    DimProduct ||--o{ FactDemand : product

    DimDate ||--o{ FactPurchaseOrder : due_date
    DimSupplier ||--o{ FactPurchaseOrder : supplier
    DimRawMaterial ||--o{ FactPurchaseOrder : material
    DimWarehouse ||--o{ FactPurchaseOrder : warehouse

    DimDate ||--o{ FactStockShortage : required_date
    DimRawMaterial ||--o{ FactStockShortage : material
    DimWarehouse ||--o{ FactStockShortage : warehouse
    DimProductionLine ||--o{ FactStockShortage : line

    DimSupplier ||--o{ DimBatch : supplies
    DimProduct ||--o{ BridgeBillOfMaterials : uses
    DimRawMaterial ||--o{ BridgeBillOfMaterials : used_in
```

## Design decisions

1. **Surrogate keys:** each dimension gets its own integer key, separate from the source system's code.
2. **History:** the first release overwrites changed dimension attributes (SCD Type 1).
3. **Stock is semi-additive:** it can be summed across warehouses, but not across dates.
4. **Expiry category:** stored with the daily snapshot, not the batch, because it changes as time passes.
5. **Shortages:** orders draw down stock in planned start order, so the same stock is not counted twice.

Airflow was chosen for orchestration, in place of SQL Server Agent, for task dependencies, retries and run history

## Assumptions to confirm

- Each facility has one warehouse, which supplies its production lines.
- The first release tracks raw material and packaging stock, not finished goods stock.
- Demand is reported only and does not change the production plan.
- FactPurchaseOrder is added to the brief's model to hold expected receipts.
