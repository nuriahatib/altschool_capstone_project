-- ============================================================================
-- STAGE 3: TRANSFORMATION LAYER - ARPU (AVERAGE REVENUE PER USER)
-- ============================================================================
-- Purpose: Average revenue per user, calculated as total revenue divided by
-- the number of distinct calendar months in which the customer had activity.
--
-- Formula: ARPU = Total Revenue / Distinct Months with Transactions
--
-- Division-by-Zero Safety:
-- COALESCE(revenue / NULLIF(months_active, 0), 0)
--
-- Explanation:
-- - If months_active = 0: NULLIF converts to NULL (no error)
-- - Then COALESCE(NULL, 0) returns 0 (safe default)
-- - If months_active > 0: Normal division proceeds
-- - Example: ₦10,000 / 2 months = ₦5,000 ARPU
--
-- Why NULLIF approach:
-- - Standard SQL idiom (recognized by all query planners)
-- - Prevents pipeline crash on division by zero
-- - Semantic clarity (NULL means "undefined", 0 means "no revenue")
-- - More concise than CASE WHEN (alternative rejected)
--
-- Used For:
-- - Customer segmentation (high-value vs low-value)
-- - Revenue forecasting (predict future revenue)
-- - Churn detection (declining ARPU = at-risk)
-- - Pricing strategy (adjust plans by ARPU tier)
--
-- Rebuild Frequency: Daily (full aggregation from agg_monthly_revenue)
--
-- Output: One row per customer with ARPU metric
-- ============================================================================

DROP TABLE IF EXISTS analytics.agg_arpu CASCADE;

CREATE TABLE analytics.agg_arpu AS
WITH monthly_activity AS (
    SELECT 
        customer_id,
        COUNT(DISTINCT revenue_month) as months_active,
        SUM(monthly_revenue) as total_revenue
    FROM analytics.agg_monthly_revenue
    GROUP BY customer_id
)
SELECT 
    customer_id,
    months_active,
    total_revenue,
    COALESCE(
        (total_revenue / NULLIF(months_active, 0))::NUMERIC(12, 2), 
        0
    ) as arpu,
    CURRENT_TIMESTAMP as aggregated_at
FROM monthly_activity;

-- Indexes for efficient querying
CREATE UNIQUE INDEX idx_agg_arpu_pk ON analytics.agg_arpu(customer_id);
CREATE INDEX idx_agg_arpu_arpu ON analytics.agg_arpu(arpu DESC);

-- Comments
COMMENT ON TABLE analytics.agg_arpu IS 'Average Revenue Per User (total revenue / distinct months). Rebuilt daily from agg_monthly_revenue.';
COMMENT ON COLUMN analytics.agg_arpu.customer_id IS 'Unique customer identifier';
COMMENT ON COLUMN analytics.agg_arpu.months_active IS 'Number of distinct calendar months with transactions';
COMMENT ON COLUMN analytics.agg_arpu.total_revenue IS 'Sum of all transactions (in naira)';
COMMENT ON COLUMN analytics.agg_arpu.arpu IS 'Average revenue per user (total_revenue / months_active, 0 if no months)';

