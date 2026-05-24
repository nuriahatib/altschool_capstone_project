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

DROP TABLE IF EXISTS analytics.agg_monthly_revenue CASCADE;

CREATE TABLE analytics.agg_monthly_revenue AS
SELECT 
    customer_id,
    DATE_TRUNC('month', transaction_date)::DATE as revenue_month,
    COALESCE(SUM(amount), 0) as monthly_revenue,
    COUNT(*) as monthly_transactions,
    CURRENT_TIMESTAMP as aggregated_at
FROM staging.stg_billing
GROUP BY customer_id, DATE_TRUNC('month', transaction_date);

-- Indexes for efficient querying
CREATE INDEX idx_agg_monthly_revenue_customer_month ON analytics.agg_monthly_revenue(customer_id, revenue_month DESC);
CREATE INDEX idx_agg_monthly_revenue_month ON analytics.agg_monthly_revenue(revenue_month DESC);

-- Comments
COMMENT ON TABLE analytics.agg_monthly_revenue IS 'Revenue by customer and calendar month. Used for ARPU and churn detection.';
COMMENT ON COLUMN analytics.agg_monthly_revenue.customer_id IS 'Unique customer identifier';
COMMENT ON COLUMN analytics.agg_monthly_revenue.revenue_month IS 'Calendar month (first day of month)';
COMMENT ON COLUMN analytics.agg_monthly_revenue.monthly_revenue IS 'Sum of transactions in that month (in naira)';
COMMENT ON COLUMN analytics.agg_monthly_revenue.monthly_transactions IS 'Count of transactions in that month';

