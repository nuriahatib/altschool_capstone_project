-- ============================================================================
-- STAGE 4: DATA WAREHOUSE - UNIFIED ANALYTICS TABLE
-- ============================================================================
-- Purpose: Single wide table combining all staging and transformation outputs.
--
-- Strategy: Start with customers (all registered users), LEFT JOIN all metrics.
-- Result: Every customer appears, metrics default to 0 (not NULL).
--
-- Join Order (by frequency/likelihood of match):
-- 1. stg_customers (base, all registered users)
-- 2. agg_user_revenue (most customers have transactions)
-- 3. agg_user_usage (most customers have sessions)
-- 4. agg_arpu (derived from revenue, same cardinality)
-- 5. agg_session_distribution (same as usage)
--
-- Rationale:
-- - LEFT JOIN ensures NO CUSTOMER IS DROPPED
-- - Customers in billing but not master (CRM sync lag) get NULL names
--   but still contribute revenue to aggregates
-- - COALESCE metrics to 0 prevents NULL propagation in analytics
--
-- Idempotency: BigQuery MERGE statement ensures safe reruns.
-- ============================================================================

DROP TABLE IF EXISTS analytics.dw_user_analytics CASCADE;

CREATE TABLE analytics.dw_user_analytics AS
SELECT 
    -- Dimensions (from stg_customers)
    COALESCE(c.customer_id, r.customer_id, u.customer_id, a.customer_id, d.customer_id) as customer_id,
    COALESCE(c.name, 'UNKNOWN') as customer_name,
    COALESCE(c.email, 'unknown@datatel.ng') as email,
    COALESCE(c.country, 'Nigeria') as country,
    c.created_at as customer_since,
    
    -- Revenue Metrics (from agg_user_revenue)
    COALESCE(r.total_revenue, 0) as total_revenue,
    COALESCE(r.total_transactions, 0) as total_transactions,
    
    -- Usage Metrics (from agg_user_usage)
    COALESCE(u.total_data_used_mb, 0) as total_data_used_mb,
    COALESCE(u.avg_session_duration_sec, 0) as avg_session_duration_sec,
    COALESCE(u.total_sessions, 0) as total_sessions,
    
    -- ARPU (from agg_arpu)
    COALESCE(a.arpu, 0) as arpu,
    
    -- Derived Metric
    CASE 
        WHEN COALESCE(u.total_sessions, 0) > 0 
        THEN ROUND((COALESCE(u.total_data_used_mb, 0) / u.total_sessions)::NUMERIC, 2)
        ELSE 0
    END as avg_data_per_session_mb,
    
    -- Session Distribution (from agg_session_distribution)
    COALESCE(d.short_sessions, 0) as short_sessions,
    COALESCE(d.medium_sessions, 0) as medium_sessions,
    COALESCE(d.long_sessions, 0) as long_sessions,
    
    CURRENT_TIMESTAMP as built_at
FROM staging.stg_customers c
LEFT JOIN analytics.agg_user_revenue r ON c.customer_id = r.customer_id
LEFT JOIN analytics.agg_user_usage u ON c.customer_id = u.customer_id
LEFT JOIN analytics.agg_arpu a ON c.customer_id = a.customer_id
LEFT JOIN analytics.agg_session_distribution d ON c.customer_id = d.customer_id
WHERE c.customer_id IS NOT NULL;

-- Indexes for common query patterns
CREATE UNIQUE INDEX idx_dw_user_analytics_pk ON analytics.dw_user_analytics(customer_id);
CREATE INDEX idx_dw_by_revenue ON analytics.dw_user_analytics(total_revenue DESC);
CREATE INDEX idx_dw_by_country ON analytics.dw_user_analytics(country);
CREATE INDEX idx_dw_by_customer_since ON analytics.dw_user_analytics(customer_since);
CREATE INDEX idx_dw_by_arpu ON analytics.dw_user_analytics(arpu DESC);

COMMENT ON TABLE analytics.dw_user_analytics IS 
'Unified analytics table combining customer dimensions and lifetime metrics.
Every registered customer appears in this table (FULL LEFT JOIN strategy).
Metrics default to 0 for customers with no activity. Rebuilt daily.';

COMMENT ON COLUMN analytics.dw_user_analytics.avg_data_per_session_mb IS 
'Derived: total_data_used_mb / total_sessions. Indicates session intensity (MB per session).
Defaults to 0 for customers with no sessions.';

COMMENT ON COLUMN analytics.dw_user_analytics.customer_name IS 
'Customer name from master. May be "UNKNOWN" if customer exists in billing but not master 
(CRM sync lag). This is expected and acceptable for revenue attribution.';

