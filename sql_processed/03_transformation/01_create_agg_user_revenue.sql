-- ============================================================================
-- STAGE 3: TRANSFORMATION LAYER - USER REVENUE AGGREGATION
-- ============================================================================
-- Purpose: Lifetime revenue metrics per customer.
--
-- Metrics:
-- - total_revenue: Sum of all transaction amounts
-- - total_transactions: Count of all transactions
--
-- Used For:
-- - Revenue analytics and customer segmentation
-- - Top-N customer queries (highest revenue)
-- - Revenue operations (total billed vs consumed)
-- - Churn detection (declining revenue = at-risk)
--
-- Rebuild Frequency: Daily (full aggregation from stg_billing)
-- Rationale: Aggregates entire history; incremental would be complex
--
-- Output: One row per customer with lifetime revenue metrics
-- ============================================================================

DROP TABLE IF EXISTS analytics.agg_user_revenue CASCADE;

CREATE TABLE analytics.agg_user_revenue AS
SELECT 
    customer_id,
    COALESCE(SUM(amount), 0) as total_revenue,
    COUNT(*) as total_transactions,
    CURRENT_TIMESTAMP as aggregated_at
FROM staging.stg_billing
GROUP BY customer_id;

-- Indexes for efficient querying
CREATE UNIQUE INDEX idx_agg_user_revenue_pk ON analytics.agg_user_revenue(customer_id);
CREATE INDEX idx_agg_user_revenue_revenue ON analytics.agg_user_revenue(total_revenue DESC);

-- Comments
COMMENT ON TABLE analytics.agg_user_revenue IS 'Lifetime revenue per customer. Rebuilt daily from stg_billing.';
COMMENT ON COLUMN analytics.agg_user_revenue.customer_id IS 'Unique customer identifier';
COMMENT ON COLUMN analytics.agg_user_revenue.total_revenue IS 'Sum of all transaction amounts (in naira)';
COMMENT ON COLUMN analytics.agg_user_revenue.total_transactions IS 'Count of all transactions';

