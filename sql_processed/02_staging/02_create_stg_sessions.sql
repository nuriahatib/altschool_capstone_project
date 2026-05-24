-- ============================================================================
-- STAGE 2: STAGING LAYER - NETWORK SESSIONS
-- ============================================================================
-- Purpose: Clean, typed, deduplicated copy of network sessions with duration.
--
-- Transformations:
-- 1. Deduplication: Keep MOST RECENT by start_time
--    Rationale: Duplicates from logging retries; latest = final state
--
-- 2. Type Casting: start_time, end_time text → TIMESTAMP
--    Rationale: Enable date filtering and duration calculation
--
-- 3. Derived Column: session_duration_sec
--    Calculation: EXTRACT(EPOCH FROM (end_time - start_time))
--    Clock Skew Handling: If end_time <= start_time, set to 0 (flags for investigation)
--
-- 4. NULL Handling: Replace data_used_mb = NULL with 0
--    Rationale: Interrupted sessions have no data; treat as zero
--
-- 5. Incremental Filter: Only load records since last run
--    Filter: start_time >= '{{ params.t_start or ds }}'::date
--
-- Output: Clean, typed, deduplicated sessions with calculated duration
-- ============================================================================

DROP TABLE IF EXISTS staging.stg_sessions CASCADE;

CREATE TABLE staging.stg_sessions AS
WITH ranked_sessions AS (
    SELECT 
        session_id,
        customer_id,
        CAST(start_time AS TIMESTAMP) as start_time,
        CAST(end_time AS TIMESTAMP) as end_time,
        COALESCE(data_used_mb, 0) as data_used_mb,
        ROW_NUMBER() OVER (
            PARTITION BY session_id 
            ORDER BY CAST(start_time AS TIMESTAMP) DESC
        ) as row_num
    FROM src_network_sessions
    WHERE session_id IS NOT NULL
      AND customer_id IS NOT NULL
      AND CAST(start_time AS DATE) >= '{{ params.t_start or ds }}'::date
)
SELECT 
    session_id,
    customer_id,
    start_time,
    end_time,
    data_used_mb,
    GREATEST(0, EXTRACT(EPOCH FROM (end_time - start_time))::INT) as session_duration_sec,
    CURRENT_TIMESTAMP as loaded_at
FROM ranked_sessions
WHERE row_num = 1;

-- Indexes for efficient querying
CREATE INDEX idx_stg_sessions_pk ON staging.stg_sessions(session_id);
CREATE INDEX idx_stg_sessions_customer ON staging.stg_sessions(customer_id);
CREATE INDEX idx_stg_sessions_date ON staging.stg_sessions(start_time DESC);

-- Comments
COMMENT ON TABLE staging.stg_sessions IS 'Clean, typed, deduplicated network sessions with calculated duration. Rebuilt daily from src_network_sessions.';
COMMENT ON COLUMN staging.stg_sessions.session_id IS 'Unique session identifier (deduplicated, most recent kept)';
COMMENT ON COLUMN staging.stg_sessions.customer_id IS 'Customer identifier (NULL records filtered out)';
COMMENT ON COLUMN staging.stg_sessions.start_time IS 'Session start timestamp (cast from text to TIMESTAMP)';
COMMENT ON COLUMN staging.stg_sessions.end_time IS 'Session end timestamp (cast from text to TIMESTAMP)';
COMMENT ON COLUMN staging.stg_sessions.data_used_mb IS 'Data consumed in megabytes (NULL replaced with 0)';
COMMENT ON COLUMN staging.stg_sessions.session_duration_sec IS 'Session duration in seconds (calculated, 0 if end_time <= start_time)';

