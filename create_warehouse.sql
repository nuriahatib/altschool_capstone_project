-- ============================================================================
-- STAGE 4: DATA WAREHOUSE - CREATE ANALYTICS TABLES
-- ============================================================================

-- 1. Create DW User Analytics (Main Analytics Table)
DROP TABLE IF EXISTS dw_user_analytics CASCADE;

CREATE TABLE dw_user_analytics AS
SELECT 
    c.customer_id,
    c.name,
    c.email,
    c.country,
    c.created_at,
    COALESCE(ur.transaction_count, 0) as total_transactions,
    COALESCE(ur.total_revenue, 0) as total_revenue,
    COALESCE(ur.avg_transaction_amount, 0) as avg_transaction_amount,
    COALESCE(uu.session_count, 0) as total_sessions,
    COALESCE(uu.total_data_used_mb, 0) as total_data_used_mb,
    COALESCE(uu.avg_data_per_session, 0) as avg_data_per_session,
    COALESCE(arpu.arpu, 0) as arpu,
    COALESCE(sd.pct_of_total_sessions, 0) as pct_of_total_sessions,
    CURRENT_TIMESTAMP as dw_loaded_at
FROM stg_customers c
LEFT JOIN agg_user_revenue ur ON c.customer_id = ur.customer_id
LEFT JOIN agg_user_usage uu ON c.customer_id = uu.customer_id
LEFT JOIN agg_arpu arpu ON c.customer_id = arpu.customer_id
LEFT JOIN agg_session_distribution sd ON c.customer_id = sd.customer_id;

CREATE INDEX idx_dw_user_analytics_pk ON dw_user_analytics(customer_id);
CREATE INDEX idx_dw_user_analytics_revenue ON dw_user_analytics(total_revenue DESC);
CREATE INDEX idx_dw_user_analytics_sessions ON dw_user_analytics(total_sessions DESC);

-- 2. Create DW User Analytics Merged (For incremental updates)
DROP TABLE IF EXISTS dw_user_analytics_merged CASCADE;

CREATE TABLE dw_user_analytics_merged AS
SELECT * FROM dw_user_analytics;

CREATE INDEX idx_dw_user_analytics_merged_pk ON dw_user_analytics_merged(customer_id);

-- Verify warehouse tables
SELECT 'dw_user_analytics' as table_name, COUNT(*) as rows FROM dw_user_analytics
UNION ALL SELECT 'dw_user_analytics_merged', COUNT(*) FROM dw_user_analytics_merged
ORDER BY table_name;

-- Show sample data
SELECT 'Sample DW Data:' as info;
SELECT 
    customer_id,
    name,
    total_revenue,
    total_sessions,
    arpu
FROM dw_user_analytics
LIMIT 5;
