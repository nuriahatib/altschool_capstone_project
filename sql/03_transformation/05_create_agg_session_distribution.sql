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

DROP TABLE IF EXISTS agg_session_distribution CASCADE;

CREATE TABLE agg_session_distribution AS
SELECT 
    customer_id,
    COUNT(*) as session_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) as pct_of_total_sessions,
    MIN(start_time) as first_session,
    MAX(start_time) as last_session,
    CURRENT_TIMESTAMP as calculated_at
FROM stg_sessions
GROUP BY customer_id;

-- Indexes for efficient querying
CREATE UNIQUE INDEX idx_agg_session_dist_pk ON agg_session_distribution(customer_id);
CREATE INDEX idx_agg_session_dist_pct ON agg_session_distribution(pct_of_total_sessions DESC);

-- Comments
COMMENT ON TABLE agg_session_distribution IS 'Session distribution and percentage per customer. Rebuilt daily from stg_sessions.';
COMMENT ON COLUMN agg_session_distribution.customer_id IS 'Unique customer identifier';
COMMENT ON COLUMN agg_session_distribution.session_count IS 'Count of sessions for this customer';
COMMENT ON COLUMN agg_session_distribution.pct_of_total_sessions IS 'Percentage of total sessions across all customers';
COMMENT ON COLUMN agg_session_distribution.first_session IS 'Timestamp of first session';
COMMENT ON COLUMN agg_session_distribution.last_session IS 'Timestamp of most recent session';
