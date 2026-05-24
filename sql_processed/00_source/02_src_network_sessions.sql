-- ============================================================================
-- SOURCE TABLE: NETWORK SESSIONS
-- ============================================================================
-- Raw data from network system. Contains clock skew, retries, and missing data.
-- This is the source of truth for all data consumption and session activity.
--
-- Issues in raw data:
-- - session_id may be NULL (incomplete sessions)
-- - customer_id may be NULL (system errors)
-- - start_time and end_time stored as text (not typed)
-- - end_time may be before start_time (clock synchronization errors)
-- - data_used_mb may be NULL (interrupted sessions)
-- - Duplicate session_id values (logging retries)
--
-- Staging layer (stg_sessions) will clean and deduplicate this data.
-- ============================================================================

CREATE TABLE IF NOT EXISTS src_network_sessions (
    session_id VARCHAR(50),
    customer_id INTEGER,
    start_time VARCHAR(50),
    end_time VARCHAR(50),
    data_used_mb NUMERIC(10, 2),
    session_date VARCHAR(50),
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE src_network_sessions IS 'Raw network sessions from source system. Contains data quality issues.';
COMMENT ON COLUMN src_network_sessions.session_id IS 'Unique session identifier (may be NULL or duplicated from retries)';
COMMENT ON COLUMN src_network_sessions.customer_id IS 'Customer identifier (may be NULL for system errors)';
COMMENT ON COLUMN src_network_sessions.start_time IS 'Session start timestamp as text (requires casting to TIMESTAMP)';
COMMENT ON COLUMN src_network_sessions.end_time IS 'Session end timestamp as text (may be before start_time due to clock skew)';
COMMENT ON COLUMN src_network_sessions.data_used_mb IS 'Data consumed in megabytes (may be NULL for interrupted sessions)';

