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
-- Idempotency: Safe for reruns.
-- ============================================================================

DROP TABLE IF EXISTS dw_user_analytics CASCADE;

CREATE TABLE dw_user_analytics AS
SELECT 
    -- Dimensions (from stg_customers)
    c.customer_id,
    c.name as customer_name,
    c.email,
    c.country,
    c.created_at as customer_since,
    
    -- Revenue Metrics (from agg_user_revenue)
    COALESCE(r.total_revenue, 0) as total_revenue,
    COALESCE(r.transaction_count, 0) as total_transactions,
    COALESCE(r.avg_transaction_amount, 0) as avg_transaction_amount,
    
    -- Usage Metrics (from agg_user_usage)
    COALESCE(u.total_data_used_mb, 0) as total_data_used_mb,
    COALESCE(u.avg_data_per_session, 0) as avg_data_per_session,
    COALESCE(u.session_count, 0) as total_sessions,
    
    -- ARPU (from agg_arpu)
    COALESCE(a.arpu, 0) as arpu,
    
    -- Session Distribution (from agg_session_distribution)
    COALESCE(d.pct_of_total_sessions, 0) as pct_of_total_sessions,
    
    CURRENT_TIMESTAMP as dw_loaded_at
FROM stg_customers c
LEFT JOIN agg_user_revenue r ON c.customer_id = r.customer_id
LEFT JOIN agg_user_usage u ON c.customer_id = u.customer_id
LEFT JOIN agg_arpu a ON c.customer_id = a.customer_id
LEFT JOIN agg_session_distribution d ON c.customer_id = d.customer_id
WHERE c.customer_id IS NOT NULL;

-- Indexes for common query patterns
CREATE UNIQUE INDEX idx_dw_user_analytics_pk ON dw_user_analytics(customer_id);
CREATE INDEX idx_dw_by_revenue ON dw_user_analytics(total_revenue DESC);
CREATE INDEX idx_dw_by_country ON dw_user_analytics(country);
CREATE INDEX idx_dw_by_customer_since ON dw_user_analytics(customer_since);
CREATE INDEX idx_dw_by_arpu ON dw_user_analytics(arpu DESC);

COMMENT ON TABLE dw_user_analytics IS 
'Unified analytics table combining customer dimensions and lifetime metrics.
Every registered customer appears in this table (LEFT JOIN strategy).
Metrics default to 0 for customers with no activity. Rebuilt daily.';

COMMENT ON COLUMN dw_user_analytics.avg_data_per_session IS 
'Average data per session in MB. Indicates session intensity.
Defaults to 0 for customers with no sessions.';

COMMENT ON COLUMN dw_user_analytics.customer_name IS 
'Customer name from master. Used for reporting and dashboards.';
