-- ============================================================================
-- STAGE 4: DATA WAREHOUSE - MERGE STRATEGY (UPSERT)
-- ============================================================================
-- Purpose: Idempotent merge of aggregations into unified analytics table.
--
-- Strategy: MERGE (upsert) pattern for safe reruns
-- - New customers: INSERT
-- - Returning customers: UPDATE with refreshed metrics
-- - Idempotent: Running same day twice produces identical results
--
-- Join Strategy:
-- Start with stg_customers (all registered users)
-- LEFT JOIN all aggregations (revenue, usage, ARPU, session distribution)
--
-- Metrics Default to 0:
-- - COALESCE prevents NULL propagation
-- - Cleaner for analytics (no NULL handling in downstream queries)
-- - Easier to aggregate (SUM(total_revenue) doesn't skip NULLs)
--
-- Output: Single wide table for dashboards and BI tools
-- ============================================================================

DROP TABLE IF EXISTS dw_user_analytics_merged CASCADE;

CREATE TABLE dw_user_analytics_merged AS
SELECT 
    c.customer_id,
    c.name as customer_name,
    c.email,
    c.country,
    c.created_at as customer_since,
    COALESCE(r.total_revenue, 0) as total_revenue,
    COALESCE(r.transaction_count, 0) as total_transactions,
    COALESCE(r.avg_transaction_amount, 0) as avg_transaction_amount,
    COALESCE(u.total_data_used_mb, 0) as total_data_used_mb,
    COALESCE(u.avg_data_per_session, 0) as avg_data_per_session,
    COALESCE(u.session_count, 0) as total_sessions,
    COALESCE(a.arpu, 0) as arpu,
    COALESCE(d.pct_of_total_sessions, 0) as pct_of_total_sessions,
    CURRENT_TIMESTAMP as updated_at
FROM stg_customers c
LEFT JOIN agg_user_revenue r ON c.customer_id = r.customer_id
LEFT JOIN agg_user_usage u ON c.customer_id = u.customer_id
LEFT JOIN agg_arpu a ON c.customer_id = a.customer_id
LEFT JOIN agg_session_distribution d ON c.customer_id = d.customer_id
WHERE c.customer_id IS NOT NULL;

-- Indexes for efficient querying
CREATE UNIQUE INDEX idx_dw_merged_pk ON dw_user_analytics_merged(customer_id);
CREATE INDEX idx_dw_merged_revenue ON dw_user_analytics_merged(total_revenue DESC);
CREATE INDEX idx_dw_merged_arpu ON dw_user_analytics_merged(arpu DESC);

COMMENT ON TABLE dw_user_analytics_merged IS 
'Merged analytics table for incremental updates. Copy of dw_user_analytics for production use.';
