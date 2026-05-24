-- ============================================================================
-- STAGE 3: TRANSFORMATION LAYER - CREATE AGGREGATION TABLES
-- ============================================================================

-- 1. Aggregate User Revenue
DROP TABLE IF EXISTS agg_user_revenue CASCADE;

CREATE TABLE agg_user_revenue AS
SELECT 
    customer_id,
    COUNT(*) as transaction_count,
    SUM(amount) as total_revenue,
    AVG(amount) as avg_transaction_amount,
    MIN(amount) as min_transaction,
    MAX(amount) as max_transaction,
    COUNT(DISTINCT currency) as currency_count,
    CURRENT_TIMESTAMP as calculated_at
FROM stg_billing
GROUP BY customer_id;

CREATE INDEX idx_agg_user_revenue_pk ON agg_user_revenue(customer_id);

-- 2. Aggregate User Usage (Sessions)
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

CREATE INDEX idx_agg_user_usage_pk ON agg_user_usage(customer_id);

-- 3. Aggregate Monthly Revenue
DROP TABLE IF EXISTS agg_monthly_revenue CASCADE;

CREATE TABLE agg_monthly_revenue AS
SELECT 
    DATE_TRUNC('month', transaction_date)::DATE as month,
    COUNT(*) as transaction_count,
    SUM(amount) as total_revenue,
    COUNT(DISTINCT customer_id) as unique_customers,
    AVG(amount) as avg_transaction,
    CURRENT_TIMESTAMP as calculated_at
FROM stg_billing
GROUP BY DATE_TRUNC('month', transaction_date);

CREATE INDEX idx_agg_monthly_revenue_month ON agg_monthly_revenue(month DESC);

-- 4. Calculate ARPU (Average Revenue Per User)
DROP TABLE IF EXISTS agg_arpu CASCADE;

CREATE TABLE agg_arpu AS
SELECT 
    ur.customer_id,
    ur.total_revenue,
    ur.transaction_count,
    CASE 
        WHEN ur.transaction_count > 0 THEN ur.total_revenue / ur.transaction_count
        ELSE 0
    END as arpu,
    CURRENT_TIMESTAMP as calculated_at
FROM agg_user_revenue ur;

CREATE INDEX idx_agg_arpu_pk ON agg_arpu(customer_id);

-- 5. Session Distribution
DROP TABLE IF EXISTS agg_session_distribution CASCADE;

CREATE TABLE agg_session_distribution AS
SELECT 
    customer_id,
    COUNT(*) as session_count,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM stg_sessions), 2) as pct_of_total_sessions,
    MIN(start_time) as first_session,
    MAX(start_time) as last_session,
    CURRENT_TIMESTAMP as calculated_at
FROM stg_sessions
GROUP BY customer_id;

CREATE INDEX idx_agg_session_dist_pk ON agg_session_distribution(customer_id);

-- Verify all aggregation tables
SELECT 'agg_user_revenue' as table_name, COUNT(*) as rows FROM agg_user_revenue
UNION ALL SELECT 'agg_user_usage', COUNT(*) FROM agg_user_usage
UNION ALL SELECT 'agg_monthly_revenue', COUNT(*) FROM agg_monthly_revenue
UNION ALL SELECT 'agg_arpu', COUNT(*) FROM agg_arpu
UNION ALL SELECT 'agg_session_distribution', COUNT(*) FROM agg_session_distribution
ORDER BY table_name;
