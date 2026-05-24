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

DROP TABLE IF EXISTS agg_user_revenue CASCADE;

CREATE TABLE agg_user_revenue AS
SELECT 
    customer_id,
    COUNT(*) as transaction_count,
    SUM(amount) as total_revenue,
    AVG(amount) as avg_transaction_amount,
    MIN(amount) as min_transaction,
    MAX(amount) as max_transaction,
    CURRENT_TIMESTAMP as calculated_at
FROM stg_billing
GROUP BY customer_id;

-- Indexes for efficient querying
CREATE UNIQUE INDEX idx_agg_user_revenue_pk ON agg_user_revenue(customer_id);
CREATE INDEX idx_agg_user_revenue_revenue ON agg_user_revenue(total_revenue DESC);

-- Comments
COMMENT ON TABLE agg_user_revenue IS 'Lifetime revenue per customer. Rebuilt daily from stg_billing.';
COMMENT ON COLUMN agg_user_revenue.customer_id IS 'Unique customer identifier';
COMMENT ON COLUMN agg_user_revenue.total_revenue IS 'Sum of all transaction amounts (in naira)';
COMMENT ON COLUMN agg_user_revenue.transaction_count IS 'Count of all transactions';
