INSERT INTO quarantine_table (record_json, source, detected_at)
WITH duplicate_sessions AS (
    SELECT session_id
    FROM src_network_sessions
    WHERE session_id IS NOT NULL
    GROUP BY session_id
    HAVING COUNT(*) > 1
)
SELECT 
    row_to_json(s)::jsonb AS record_json, 
    'src_network_sessions' AS source, 
    CURRENT_TIMESTAMP AS detected_at
FROM src_network_sessions s
INNER JOIN duplicate_sessions ds ON s.session_id = ds.session_id;

