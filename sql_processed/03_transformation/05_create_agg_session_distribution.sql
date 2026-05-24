-- ============================================================================
-- STAGE 3: TRANSFORMATION LAYER - SESSION DISTRIBUTION & BUCKETS
-- ============================================================================
-- Purpose: Classify sessions by duration and count per customer.
--
-- Session Classification:
-- - SHORT: < 60 seconds (quick data checks, email sync, status updates)
-- - MEDIUM: 60-299 seconds (web browsing, streaming, social media)
-- - LONG: >= 300 seconds (video streaming, file transfers, power users)
--
-- Metrics:
-- - short_sessions: Count of sessions < 60 seconds
-- - medium_sessions: Count of sessions 60-299 seconds
-- - long_sessions: Count of sessions >= 300 seconds
--
-- Used For:
-- - Engagement profiling (power users = long sessions)
-- - Churn detection (power users rarely churn)
-- - Data plan recommendations (long-session users need higher limits)
-- - Network capacity planning (long sessions consume more data)
-- - Usage pattern analysis (time-of-day, day-of-week trends)
--
-- Rebuild Frequency: Daily (full aggregation from stg_sessions)
-- Rationale: Aggregates entire history; incremental would be complex
--
-- Output: One row per customer with session distribution metrics
-- ============================================================================

DROP TABLE IF EXISTS analytics.agg_session_distribution CASCADE;

CREATE TABLE analytics.agg_session_distribution AS
WITH session_classification AS (
    SELECT 
        customer_id,
        CASE 
            WHEN session_duration_sec < 60 THEN 'short'
            WHEN session_duration_sec < 300 THEN 'medium'
            ELSE 'long'
        END as session_type
    FROM staging.stg_sessions
)
SELECT 
    customer_id,
    COALESCE(SUM(CASE WHEN session_type = 'short' THEN 1 ELSE 0 END), 0) as short_sessions,
    COALESCE(SUM(CASE WHEN session_type = 'medium' THEN 1 ELSE 0 END), 0) as medium_sessions,
    COALESCE(SUM(CASE WHEN session_type = 'long' THEN 1 ELSE 0 END), 0) as long_sessions,
    CURRENT_TIMESTAMP as aggregated_at
FROM session_classification
GROUP BY customer_id;

-- Indexes for efficient querying
CREATE UNIQUE INDEX idx_agg_session_dist_pk ON analytics.agg_session_distribution(customer_id);
CREATE INDEX idx_agg_session_dist_long ON analytics.agg_session_distribution(long_sessions DESC);

-- Comments
COMMENT ON TABLE analytics.agg_session_distribution IS 'Session distribution by duration category per customer. Rebuilt daily from stg_sessions.';
COMMENT ON COLUMN analytics.agg_session_distribution.customer_id IS 'Unique customer identifier';
COMMENT ON COLUMN analytics.agg_session_distribution.short_sessions IS 'Count of sessions < 60 seconds';
COMMENT ON COLUMN analytics.agg_session_distribution.medium_sessions IS 'Count of sessions 60-299 seconds';
COMMENT ON COLUMN analytics.agg_session_distribution.long_sessions IS 'Count of sessions >= 300 seconds';

