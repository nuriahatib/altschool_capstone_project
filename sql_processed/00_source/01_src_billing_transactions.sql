-- ============================================================================
-- SOURCE TABLE: BILLING TRANSACTIONS
-- ============================================================================
-- Raw data from billing system. Contains retries, NULLs, and formatting issues.
-- This is the source of truth for all financial transactions.
--
-- Issues in raw data:
-- - transaction_id may be NULL (failed transactions)
-- - customer_id may be NULL (system errors)
-- - amount may be NULL (incomplete records)
-- - transaction_date stored as text (not typed)
-- - Duplicate transaction_id values (system retries)
-- - Negative amounts (reversals, not properly flagged)
--
-- Staging layer (stg_billing) will clean and deduplicate this data.
-- ============================================================================

CREATE TABLE IF NOT EXISTS src_billing_transactions (
    transaction_id VARCHAR(50),
    customer_id INTEGER,
    amount NUMERIC(12, 2),
    currency VARCHAR(10),
    transaction_date VARCHAR(50),
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE src_billing_transactions IS 'Raw billing transactions from source system. Contains data quality issues.';
COMMENT ON COLUMN src_billing_transactions.transaction_id IS 'Unique transaction identifier (may be NULL or duplicated from retries)';
COMMENT ON COLUMN src_billing_transactions.customer_id IS 'Customer identifier (may be NULL for failed transactions)';
COMMENT ON COLUMN src_billing_transactions.amount IS 'Billed amount in naira (may be NULL or negative)';
COMMENT ON COLUMN src_billing_transactions.transaction_date IS 'Transaction timestamp as text (requires casting to TIMESTAMP)';

