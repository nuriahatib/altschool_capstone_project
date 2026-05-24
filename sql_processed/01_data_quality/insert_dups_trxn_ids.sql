INSERT INTO quarantine_table (record_json, source, detected_at)
WITH duplicate_transactions AS (
    SELECT transaction_id
    FROM src_billing_transactions
    WHERE transaction_id IS NOT NULL
    GROUP BY transaction_id
    HAVING COUNT(*) > 1
)
SELECT 
    row_to_json(t)::jsonb AS record_json, 
    'src_billing_transactions' AS source, 
    CURRENT_TIMESTAMP AS detected_at
FROM src_billing_transactions t
INNER JOIN duplicate_transactions dt ON t.transaction_id = dt.transaction_id;

