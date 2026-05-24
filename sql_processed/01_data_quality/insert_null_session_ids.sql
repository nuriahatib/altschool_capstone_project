INSERT INTO quarantine_table (record_json, source, detected_at)
SELECT 
    row_to_json(s)::jsonb AS record_json, 
    'src_network_sessions' AS source, 
    CURRENT_TIMESTAMP AS detected_at
FROM src_network_sessions s
WHERE session_id IS NULL;

