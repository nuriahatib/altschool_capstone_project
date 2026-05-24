-- ============================================================================
-- FIX STAGING LAYER - CREATE SCHEMA AND TABLES
-- ============================================================================

-- Step 1: Create staging schema
CREATE SCHEMA IF NOT EXISTS staging;

-- Step 2: Create staging tables in public schema (simpler approach)

-- Staging: Billing Transactions
DROP TABLE IF EXISTS stg_billing CASCADE;

CREATE TABLE stg_billing AS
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

CREATE INDEX idx_stg_billing_pk ON stg_billing(transaction_id);
CREATE INDEX idx_stg_billing_customer ON stg_billing(customer_id);
CREATE INDEX idx_stg_billing_date ON stg_billing(transaction_date DESC);

-- Staging: Network Sessions
DROP TABLE IF EXISTS stg_sessions CASCADE;

CREATE TABLE stg_sessions AS
WITH ranked_sessions AS (
    SELECT 
        session_id,
        customer_id,
        start_time,
        end_time,
        data_used_mb,
        ROW_NUMBER() OVER (
            PARTITION BY session_id 
            ORDER BY start_time DESC
        ) as row_num
    FROM src_network_sessions
    WHERE session_id IS NOT NULL
      AND customer_id IS NOT NULL
)
SELECT 
    session_id,
    customer_id,
    start_time,
    end_time,
    data_used_mb,
    CURRENT_TIMESTAMP as loaded_at
FROM ranked_sessions
WHERE row_num = 1;

CREATE INDEX idx_stg_sessions_pk ON stg_sessions(session_id);
CREATE INDEX idx_stg_sessions_customer ON stg_sessions(customer_id);

-- Staging: Customers
DROP TABLE IF EXISTS stg_customers CASCADE;

CREATE TABLE stg_customers AS
SELECT DISTINCT
    customer_id,
    name,
    email,
    country,
    created_at,
    CURRENT_TIMESTAMP as loaded_at
FROM src_customers
WHERE customer_id IS NOT NULL;

CREATE INDEX idx_stg_customers_pk ON stg_customers(customer_id);
CREATE INDEX idx_stg_customers_email ON stg_customers(email);

-- Verify staging tables
SELECT 'stg_billing' as table_name, COUNT(*) as rows FROM stg_billing
UNION ALL SELECT 'stg_sessions', COUNT(*) FROM stg_sessions
UNION ALL SELECT 'stg_customers', COUNT(*) FROM stg_customers;
