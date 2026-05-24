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

DROP TABLE IF EXISTS analytics.agg_user_usage CASCADE;

CREATE TABLE analytics.agg_user_usage AS
SELECT 
    customer_id,
    COALESCE(SUM(data_used_mb), 0) as total_data_used_mb,
    CASE 
        WHEN COUNT(*) > 0 THEN ROUND(AVG(session_duration_sec)::NUMERIC, 2)
        ELSE 0
    END as avg_session_duration_sec,
    COUNT(*) as total_sessions,
    CURRENT_TIMESTAMP as aggregated_at
FROM staging.stg_sessions
GROUP BY customer_id;

CREATE UNIQUE INDEX idx_agg_user_usage_pk ON analytics.agg_user_usage(customer_id);
CREATE INDEX idx_agg_user_usage_data ON analytics.agg_user_usage(total_data_used_mb DESC);

COMMENT ON TABLE analytics.agg_user_usage IS 
'Lifetime network usage per customer. Rebuilt daily from stg_sessions.';

COMMENT ON COLUMN analytics.agg_user_usage.avg_session_duration_sec IS 
'Mean duration in seconds across all sessions. Rounded to 2 decimals.';

