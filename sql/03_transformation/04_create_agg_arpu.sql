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

DROP TABLE IF EXISTS agg_arpu CASCADE;

CREATE TABLE agg_arpu AS
SELECT 
    customer_id,
    total_revenue,
    transaction_count,
    CASE 
        WHEN transaction_count > 0 THEN (total_revenue / transaction_count)::NUMERIC(12, 2)
        ELSE 0
    END as arpu,
    CURRENT_TIMESTAMP as calculated_at
FROM agg_user_revenue;

-- Indexes for efficient querying
CREATE UNIQUE INDEX idx_agg_arpu_pk ON agg_arpu(customer_id);
CREATE INDEX idx_agg_arpu_arpu ON agg_arpu(arpu DESC);

-- Comments
COMMENT ON TABLE agg_arpu IS 'Average Revenue Per User (total revenue / transaction count). Rebuilt daily from agg_user_revenue.';
COMMENT ON COLUMN agg_arpu.customer_id IS 'Unique customer identifier';
COMMENT ON COLUMN agg_arpu.total_revenue IS 'Sum of all transactions (in naira)';
COMMENT ON COLUMN agg_arpu.transaction_count IS 'Count of all transactions';
COMMENT ON COLUMN agg_arpu.arpu IS 'Average revenue per user (total_revenue / transaction_count, 0 if no transactions)';
