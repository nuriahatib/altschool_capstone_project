INSERT INTO quarantine_table (record_json, source, detected_at)
SELECT 
    row_to_json(t)::jsonb AS record_json, 
    'src_billing_transactions' AS source, 
    CURRENT_TIMESTAMP AS detected_at
FROM src_billing_transactions t
WHERE transaction_id IS NULL;

