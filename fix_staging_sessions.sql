-- Create staging sessions table with minimal disk usage

DROP TABLE IF EXISTS stg_sessions CASCADE;

-- Create table directly without CTE to save disk space
CREATE TABLE stg_sessions AS
SELECT DISTINCT ON (session_id)
    session_id,
    customer_id,
    start_time,
    end_time,
    data_used_mb,
    CURRENT_TIMESTAMP as loaded_at
FROM src_network_sessions
WHERE session_id IS NOT NULL
  AND customer_id IS NOT NULL
ORDER BY session_id, start_time DESC;

CREATE INDEX idx_stg_sessions_pk ON stg_sessions(session_id);
CREATE INDEX idx_stg_sessions_customer ON stg_sessions(customer_id);

-- Verify
SELECT COUNT(*) as stg_sessions_rows FROM stg_sessions;
