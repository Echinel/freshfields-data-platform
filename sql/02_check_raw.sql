USE FreshFields;
SELECT file_name, row_count, status, loaded_at FROM raw.load_log ORDER BY loaded_at DESC, file_name;
SELECT COUNT(*) AS inventory_rows FROM raw.inventory;
SELECT * FROM raw.stock_movements WHERE movement_type = 'recieved';