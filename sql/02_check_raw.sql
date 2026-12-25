USE FreshFields;
SELECT COUNT(*) AS clean_rows FROM staging.stg_inventory;
SELECT raw_snapshot_date, material_code, reject_reason FROM staging.quarantine_inventory;
SELECT movement_id, movement_type, reject_reason FROM staging.quarantine_stock_movements;