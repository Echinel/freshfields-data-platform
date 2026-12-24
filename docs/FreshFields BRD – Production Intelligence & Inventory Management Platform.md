# Business Requirements Document: Production Intelligence & Inventory Management Platform

FreshFields Manufacturing Ltd. (fictional) · Version 0.1 Draft · 24 December 2026 · Prepared by the Data & Analytics Department

## 1. Document control

| Item | Detail |
| --- | --- |
| Project sponsor | Head of Operations |
| Project owner | Data & Analytics Department |
| Status | Draft for review |
| Source | Project Brief, version 1.0 |

Requirements marked **(Proposed)** fill gaps in the Project Brief and need stakeholder agreement before they are final.

## 2. Executive summary

FreshFields makes ready meals, bakery products, sauces and chilled foods for UK supermarkets, wholesalers and independent retailers. Stock, production, delivery and demand data sit in separate spreadsheets and systems, so managers cannot see reliably what is available, what is about to expire or what will run short.

This project will build a central data warehouse, fed by automated daily pipelines, with Power BI dashboards on top. Its main outcome is that material shortages and expiry risks are seen before they disrupt production.

## 3. Business context

The company is headquartered in Birmingham, with 2 manufacturing facilities, about 250 employees, 45 suppliers, 120 active products and 300 raw materials. It produces daily, both make-to-stock (from forecasts) and make-to-order (from confirmed orders).

| Problem today | Business impact | Desired future state |
| --- | --- | --- |
| Stock held in separate spreadsheets and systems | No single view across facilities | One consolidated stock position |
| Poor visibility of expiry dates | Waste, financial loss, food safety risk | Materials at risk flagged daily |
| Shortages found as production starts | Delays, missed deliveries, emergency buying, higher cost | Shortages flagged in advance |
| Reports combined by hand | Slow and inconsistent reporting | Automated, consistent reporting |
| No consolidated production view | Output, consumption and waste hard to track | Production KPIs in one place |

## 4. Objectives

| ID | Objective |
| --- | --- |
| OBJ-1 | Consolidate inventory, expiry, demand and production data in one warehouse |
| OBJ-2 | Load data automatically every day |
| OBJ-3 | Identify materials and products approaching expiry |
| OBJ-4 | Calculate available stock and forecast material requirements |
| OBJ-5 | Flag raw material shortages before production begins |
| OBJ-6 | Report production performance through dashboards |
| OBJ-7 | Reduce manual reporting and improve accuracy and accessibility |

## 5. Scope

### In scope

- Synthetic source data covering products, materials, suppliers, inventory, stock movements, expiry, production and demand.
- Raw, staging and warehouse layers in SQL Server, with dbt transformations and a star schema.
- Automated, incremental daily loads with data quality checks and logging.
- Power BI dashboards for executive, inventory, expiry and production users.

### Out of scope

ERP replacement, a procurement platform, automated purchase order approval, real-time IoT integration, a customer ordering platform, machine learning demand forecasting and direct links to live supermarket systems.

## 6. Stakeholders

| Stakeholder | Interest or responsibility |
| --- | --- |
| Head of Operations | Sponsor; final sign-off |
| Production Manager | Production requirements and shortage visibility |
| Warehouse Manager | Stock levels and expiry |
| Procurement Manager | Suppliers and replenishment |
| Finance Manager | Inventory valuation |
| Business Analyst | Requirements and documentation |
| Data Engineer | Pipelines and warehouse |
| BI Developer | Dashboards |

## 7. Functional requirements

Priority: **Must** is needed for success; **Should** adds value but can follow.

| ID | Requirement | Priority | Objective |
| --- | --- | --- | --- |
| FR-01 | Ingest all agreed source datasets into the raw layer, unchanged, with load date and source file name | Must | OBJ-1 |
| FR-02 | Run the daily load automatically in dependency order | Must | OBJ-2 |
| FR-03 | Load only new or changed records, and allow a rerun without creating duplicates | Must | OBJ-2 |
| FR-04 | Standardise dates, identifiers, quantities and units of measure | Must | OBJ-7 |
| FR-05 | Reject or quarantine invalid records and record why | Must | OBJ-7 |
| FR-06 | Model the data as facts and dimensions | Must | OBJ-1 |
| FR-07 | Calculate available stock by material, batch and warehouse | Must | OBJ-4 |
| FR-08 | Calculate material requirements from the production plan and Bill of Materials (BOM) | Must | OBJ-4 |
| FR-09 | Forecast stock balances and flag shortages with material, date, quantity and production line | Must | OBJ-5 |
| FR-10 | Categorise batches by expiry, with configurable thresholds | Must | OBJ-3 |
| FR-11 | Report planned against actual production, consumption and waste | Must | OBJ-6 |
| FR-12 | Provide the four dashboard pages in section 11 | Must | OBJ-6 |
| FR-13 | Log each run and alert the data team when it fails | Should | OBJ-2 |

## 8. Business rules

| ID | Rule |
| --- | --- |
| BR-01 | Available Stock = On-Hand − Reserved − Quarantined |
| BR-02 | Required Material = Planned Production Quantity × Material Quantity per Finished Product |
| BR-03 | Forecast Stock Balance = Available Stock + Expected Receipts − Forecast Material Requirement |
| BR-04 | A shortage exists when the Forecast Stock Balance is below zero |
| BR-05 | Expired: expiry date before the reporting date |
| BR-06 | Critical: expires within 0 to 7 days |
| BR-07 | Warning: expires within 8 to 30 days |
| BR-08 | Healthy: expires after 30 days |
| BR-09 | **(Proposed)** Expired stock is excluded from Available Stock, without being subtracted twice if also quarantined |
| BR-10 | **(Proposed)** Forecast balances run cumulatively by date, so two production runs cannot use the same stock |

Expiry categories support reporting only. They do not replace formal food safety procedures.

**Worked example (illustrative figures).** A plan for 5,000 units of Chicken & Mushroom Pasta at 0.12 kg of chicken per unit needs 600 kg. With 500 kg on hand, 40 kg reserved, 10 kg quarantined and 100 kg due in time, available stock is 450 kg and the forecast balance is 450 + 100 − 600 = −50 kg. A 50 kg shortage is flagged.

## 9. KPI definitions

The formulas below are **(Proposed)** and need agreement, especially with Finance and Production.

| KPI | Proposed calculation |
| --- | --- |
| Total Inventory Value | Sum of available quantity × unit cost |
| Stock Availability % | Required materials with no shortage ÷ all required materials |
| Number of Stock Shortages | Distinct materials with a forecast shortage in the selected period |
| Expiring Stock Quantity | Quantity in Critical or Warning batches |
| Expired Stock Quantity | Quantity in Expired batches |
| Production Plan Attainment % | Actual quantity ÷ planned quantity |
| Production Variance | Actual quantity − planned quantity |
| Material Waste % | Wasted quantity ÷ (consumed + wasted quantity) |
| Stock Turnover | Value consumed in a period ÷ average inventory value |
| On-Time Production % | Orders completed by planned finish ÷ orders due |

Quantities in different units, such as kg and packs, must not be added together.

## 10. Data requirements

| Dataset | Key content | Frequency |
| --- | --- | --- |
| Products | Finished goods and categories | As required |
| Raw materials | Ingredients, packaging, unit of measure | As required |
| Suppliers | Details and lead times | As required |
| Inventory | On-hand, reserved and quarantined by batch and warehouse | Daily |
| Stock movements | Receipts, consumption, adjustments, transfers, waste | Daily |
| Expiry | Batch numbers and expiry dates | Daily |
| Production plan | Planned quantity, line, planned start and finish | Daily |
| Production actuals | Actual quantity, consumption, completion time | Daily |
| Customer demand | Orders and forecasts | Daily |
| Bill of Materials **(Proposed)** | Material quantity per finished product | As required |
| Expected receipts **(Proposed)** | Open purchase orders, quantity and due date | Daily |
| Warehouses and production lines **(Proposed)** | Reference details | As required |
| Material costs **(Proposed)** | Unit cost and effective date | As required |

### Planned warehouse model

- **Facts:** inventory snapshot, stock movement, production, material consumption, demand, stock shortage.
- **Dimensions:** date, product, raw material, supplier, warehouse, batch, production line.

The level of detail (grain) of each fact table will be fixed during data design.

## 11. Reporting requirements

| Page | Main users | Content |
| --- | --- | --- |
| Executive Overview | Head of Operations | Inventory value, shortages, plan attainment, expiring stock, availability, production trends |
| Inventory & Stock | Warehouse team | Stock by warehouse and material, value by category, movements, available against reserved |
| Expiry & Waste | Warehouse and operations | Expiring in 7 and 30 days, expired stock, value at risk, risk by warehouse and supplier |
| Production & Shortage | Production and procurement | Planned against actual, requirements, shortages by line, variance, consumption trends |

## 12. Non-functional requirements

| ID | Requirement |
| --- | --- |
| NFR-01 | **(Proposed)** Daily data is ready by 06:00 UK time, before production planning |
| NFR-02 | **(Proposed)** The daily pipeline finishes within 30 minutes |
| NFR-03 | Reruns give the same result |
| NFR-04 | Every warehouse record can be traced to its source load |
| NFR-05 | Passwords and connection details are never committed to GitHub |
| NFR-06 | Code is version-controlled and another person can set it up from the README |

## 13. Assumptions, constraints and dependencies

- All data is synthetic, and stock data is available daily.
- Every material has a unique identifier, and batches and expiry dates exist where applicable.
- Every finished product has a BOM.
- Production schedules and supplier lead times are available before they are needed.
- SQL Server is the database and Power BI is the reporting tool.
- The estimated duration is 8 weeks.

## 14. Risks

| Risk | Impact | Mitigation |
| --- | --- | --- |
| Poor data quality | Wrong stock figures | Automated data tests |
| Missing source records | Incomplete reports | Mandatory fields and row count checks |
| Incorrect BOM | Wrong material requirements | Validate BOM relationships |
| Incorrect expiry dates | Misleading expiry reports | Date validation rules |
| Pipeline failure | Late reports | Logging and alerts |
| Wrong calculations | Unreliable KPIs | Documented and tested business rules |

## 15. Acceptance criteria

| ID | The project is accepted when |
| --- | --- |
| AC-01 | All agreed datasets load into SQL Server |
| AC-02 | Daily loads run successfully, and a rerun creates no duplicates |
| AC-03 | Raw, staging and warehouse layers exist and support the required queries |
| AC-04 | Available stock and shortage test scenarios give the expected results |
| AC-05 | Expiry categories are correct at the boundary days: −1, 0, 7, 8, 30 and 31 |
| AC-06 | Production KPIs reconcile to the underlying records |
| AC-07 | Dashboard figures match warehouse queries |
| AC-08 | Technical and business documentation is complete |

## 16. Delivery plan

| Week | Phase | Main output |
| --- | --- | --- |
| 1 | Discovery | Agreed BRD |
| 2 | Data design | Architecture, data model, data dictionary, source-to-target mapping |
| 3 | Data generation | Synthetic datasets |
| 4 | Data engineering | Ingestion, raw and staging layers |
| 5 | Warehouse | dbt models and star schema |
| 6 | Testing | Data quality and pipeline test results |
| 7 | Reporting | Power BI dashboards |
| 8 | Deployment | README, GitHub repository, final presentation |

## 17. Open questions

1. Does inventory value cover available stock only, or all stock on hand?
2. How many days ahead should shortages be forecast? Proposed: 14.
3. Should confirmed orders and forecasts change the production plan, or are they reported only?
4. Do finished goods need expiry and stock tracking in the first release?
5. Are the 06:00 readiness time and 30-minute run time acceptable?

## 18. Approval

| Role | Name | Decision | Date |
| --- | --- | --- | --- |
| Head of Operations |  |  |  |
| Data & Analytics lead |  |  |  |
