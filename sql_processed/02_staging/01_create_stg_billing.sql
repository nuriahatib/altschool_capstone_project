-- ============================================================================
-- STAGE 2: STAGING LAYER - BILLING TRANSACTIONS
-- ============================================================================
-- Purpose: Clean, typed, deduplicated copy of billing transactions.
--
-- Transformations:
-- 1. Deduplication: Keep MOST RECENT by transaction_date
--    Rationale: Duplicates from source retries; latest = confirmation/correction
--    Alternative rejected: Keep first (freezes errors), keep all (double-counts)
--
-- 2. NULL Handling: Replace amount = NULL with 0
--    Rationale: Failed transactions have no amount; treat as zero
--
-- 3. Type Casting: transaction_date text → TIMESTAMP
--    Rationale: Enable date filtering and aggregation
--
-- 4. Incremental Filter: Only load records since last run
--    Filter: transaction_date >= '{{ params.t_start or ds }}'::date
--
-- Output: Clean, typed, deduplicated billing data ready for aggregation
-- ============================================================================

DROP TABLE IF EXISTS staging.stg_billing CASCADE;

CREATE TABLE staging.stg_billing AS
WITH ranked_transactions AS (
    SELECT 
        transaction_id,
        customer_id,
        COALESCE(amount, 0) as amount,
        currency,
        CAST(transaction_date AS TIMESTAMP) as transaction_date,
        ROW_NUMBER() OVER (
            PARTITION BY transaction_id 
            ORDER BY CAST(transaction_date AS TIMESTAMP) DESC
        ) as row_num
    FROM src_billing_transactions
    WHERE transaction_id IS NOT NULL
      AND customer_id IS NOT NULL
      AND CAST(transaction_date AS DATE) >= '{{ params.t_start or ds }}'::date
)
SELECT 
    transaction_id,
    customer_id,
    amount,
    currency,
    transaction_date,
    CURRENT_TIMESTAMP as loaded_at
FROM ranked_transactions
WHERE row_num = 1;

-- Indexes for efficient querying
CREATE INDEX idx_stg_billing_pk ON staging.stg_billing(transaction_id);
CREATE INDEX idx_stg_billing_customer ON staging.stg_billing(customer_id);
CREATE INDEX idx_stg_billing_date ON staging.stg_billing(transaction_date DESC);

-- Comments
COMMENT ON TABLE staging.stg_billing IS 'Clean, typed, deduplicated billing transactions. Rebuilt daily from src_billing_transactions.';
COMMENT ON COLUMN staging.stg_billing.transaction_id IS 'Unique transaction identifier (deduplicated, most recent kept)';
COMMENT ON COLUMN staging.stg_billing.customer_id IS 'Customer identifier (NULL records filtered out)';
COMMENT ON COLUMN staging.stg_billing.amount IS 'Billed amount in naira (NULL replaced with 0)';
COMMENT ON COLUMN staging.stg_billing.transaction_date IS 'Transaction timestamp (cast from text to TIMESTAMP)';

