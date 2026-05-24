-- ============================================================================
-- STAGE 3: TRANSFORMATION LAYER - MONTHLY REVENUE AGGREGATION
-- ============================================================================
-- Purpose: Revenue per customer per calendar month.
--
-- Metrics:
-- - revenue_month: Calendar month (YYYY-MM-01)
-- - monthly_revenue: Sum of transactions in that month
-- - monthly_transactions: Count of transactions in that month
--
-- Used For:
-- - ARPU calculation (revenue per distinct month)
-- - Seasonality analysis (revenue peaks in Q4?)
-- - Monthly trend reporting (revenue growth/decline)
-- - Churn detection (inactive for N consecutive months)
--
-- Rebuild Frequency: Daily (full aggregation from stg_billing)
-- Rationale: Aggregates entire history; incremental would be complex
--
-- Output: One row per customer per month with monthly revenue metrics
-- ============================================================================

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

-- Indexes for efficient querying
CREATE INDEX idx_agg_monthly_revenue_month ON agg_monthly_revenue(month DESC);

-- Comments
COMMENT ON TABLE agg_monthly_revenue IS 'Revenue by calendar month. Used for trend analysis and forecasting.';
COMMENT ON COLUMN agg_monthly_revenue.month IS 'Calendar month (first day of month)';
COMMENT ON COLUMN agg_monthly_revenue.total_revenue IS 'Sum of transactions in that month (in naira)';
COMMENT ON COLUMN agg_monthly_revenue.transaction_count IS 'Count of transactions in that month';
