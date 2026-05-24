-- ============================================================================
-- STAGE 3: TRANSFORMATION LAYER - USER USAGE AGGREGATION
-- ============================================================================
-- Purpose: Lifetime network consumption metrics per customer.
--
-- Metrics:
-- - total_data_used_mb: Sum of all session data consumption
-- - avg_session_duration_sec: Mean session length (seconds)
-- - total_sessions: Count of all sessions
-- - avg_data_per_session_mb: Derived during warehouse build (total_data / total_sessions)
--
-- Used for:
-- - Network capacity planning (high-data users)
-- - Data plan recommendations (usage patterns)
-- - Churn detection (declining usage = at-risk customer)
-- ============================================================================

DROP TABLE IF EXISTS agg_user_usage CASCADE;

CREATE TABLE agg_user_usage AS
SELECT 
    customer_id,
    COUNT(*) as session_count,
    SUM(CAST(data_used_mb AS NUMERIC)) as total_data_used_mb,
    AVG(CAST(data_used_mb AS NUMERIC)) as avg_data_per_session,
    MAX(CAST(data_used_mb AS NUMERIC)) as max_data_session,
    CURRENT_TIMESTAMP as calculated_at
FROM stg_sessions
GROUP BY customer_id;

CREATE UNIQUE INDEX idx_agg_user_usage_pk ON agg_user_usage(customer_id);
CREATE INDEX idx_agg_user_usage_data ON agg_user_usage(total_data_used_mb DESC);

COMMENT ON TABLE agg_user_usage IS 
'Lifetime network usage per customer. Rebuilt daily from stg_sessions.';

COMMENT ON COLUMN agg_user_usage.avg_data_per_session IS 
'Mean data consumption in MB across all sessions.';
