-- ============================================================================
-- STAGE 0: SOURCE DATA LOADING
-- ============================================================================
-- Purpose: Load raw data from CSV files into source tables.
--
-- This script:
-- 1. Creates source tables (if not exist)
-- 2. Loads CSV data from sql/00_source/ directory
-- 3. Validates row counts
--
-- Data Sources:
-- - src_billing_transactions.csv: 1,530,000 rows
-- - src_network_sessions.csv: 3,060,000 rows
-- - src_customers.csv: 101,000 rows
--
-- Total: 4,691,000 rows of raw data
--
-- Note: This script uses PostgreSQL COPY command.
-- Adjust file paths if running from different directory.
-- ============================================================================

-- ============================================================================
-- 1. CREATE SOURCE TABLES
-- ============================================================================

-- Billing Transactions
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

-- Network Sessions
CREATE TABLE IF NOT EXISTS src_network_sessions (
    session_id VARCHAR(50),
    customer_id INTEGER,
    start_time VARCHAR(50),
    end_time VARCHAR(50),
    data_used_mb NUMERIC(10, 2),
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE src_network_sessions IS 'Raw network session data from telecom system. Contains duplicates and NULLs.';
COMMENT ON COLUMN src_network_sessions.session_id IS 'Unique session identifier (may be NULL or duplicated)';
COMMENT ON COLUMN src_network_sessions.customer_id IS 'Customer identifier (may be NULL)';
COMMENT ON COLUMN src_network_sessions.start_time IS 'Session start time as text (requires casting to TIMESTAMP)';
COMMENT ON COLUMN src_network_sessions.end_time IS 'Session end time as text (requires casting to TIMESTAMP)';
COMMENT ON COLUMN src_network_sessions.data_used_mb IS 'Data consumed in MB (may be NULL)';

-- Customers
CREATE TABLE IF NOT EXISTS src_customers (
    customer_id INTEGER,
    name VARCHAR(255),
    email VARCHAR(255),
    country VARCHAR(100),
    created_at VARCHAR(50),
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE src_customers IS 'Raw customer master data from CRM system. Contains duplicates and NULLs.';
COMMENT ON COLUMN src_customers.customer_id IS 'Unique customer identifier (may be duplicated)';
COMMENT ON COLUMN src_customers.name IS 'Customer name (may be NULL or inconsistently formatted)';
COMMENT ON COLUMN src_customers.email IS 'Customer email (may be NULL or inconsistently formatted)';
COMMENT ON COLUMN src_customers.country IS 'Customer country (may be NULL)';
COMMENT ON COLUMN src_customers.created_at IS 'Customer registration date as text (requires casting to TIMESTAMP)';

-- ============================================================================
-- 2. LOAD DATA FROM CSV FILES
-- ============================================================================

-- Load Billing Transactions
-- Note: Adjust file path based on your working directory
-- If running from workspace root: sql/00_source/src_billing_transactions.csv
-- If running from sql directory: 00_source/src_billing_transactions.csv
\COPY src_billing_transactions (transaction_id, customer_id, amount, currency, transaction_date) 
FROM 'sql/00_source/src_billing_transactions.csv' 
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load Network Sessions
\COPY src_network_sessions (session_id, customer_id, start_time, end_time, data_used_mb) 
FROM 'sql/00_source/src_network_sessions.csv' 
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load Customers
\COPY src_customers (customer_id, name, email, country, created_at) 
FROM 'sql/00_source/src_customers.csv' 
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- ============================================================================
-- 3. VERIFY DATA LOADED
-- ============================================================================

-- Check row counts
SELECT 'src_billing_transactions' as table_name, COUNT(*) as rows FROM src_billing_transactions
UNION ALL SELECT 'src_network_sessions', COUNT(*) FROM src_network_sessions
UNION ALL SELECT 'src_customers', COUNT(*) FROM src_customers;

-- Expected output:
-- table_name                | rows
-- ========================|=========
-- src_billing_transactions | 1530000
-- src_network_sessions     | 3060000
-- src_customers            | 101000

-- ============================================================================
-- 4. CREATE INDEXES (OPTIONAL)
-- ============================================================================

-- Billing Transactions Indexes
CREATE INDEX IF NOT EXISTS idx_src_billing_pk ON src_billing_transactions(transaction_id);
CREATE INDEX IF NOT EXISTS idx_src_billing_customer ON src_billing_transactions(customer_id);

-- Network Sessions Indexes
CREATE INDEX IF NOT EXISTS idx_src_sessions_pk ON src_network_sessions(session_id);
CREATE INDEX IF NOT EXISTS idx_src_sessions_customer ON src_network_sessions(customer_id);

-- Customers Indexes
CREATE INDEX IF NOT EXISTS idx_src_customers_pk ON src_customers(customer_id);
CREATE INDEX IF NOT EXISTS idx_src_customers_email ON src_customers(email);

-- ============================================================================
-- NOTES
-- ============================================================================
-- 
-- This script loads raw data from CSV files into PostgreSQL.
-- 
-- If you get "file not found" errors:
-- 1. Check that CSV files exist in sql/00_source/ directory
-- 2. Verify file paths are correct (relative to psql working directory)
-- 3. Ensure you have read permissions on the CSV files
-- 
-- If you get "permission denied" errors:
-- 1. Check PostgreSQL server has read access to the CSV files
-- 2. On Windows, ensure file paths use forward slashes (/) not backslashes (\)
-- 3. Consider using absolute paths if relative paths don't work
-- 
-- Alternative: Use Python script (load_data_fast.py) for faster loading
-- 
-- ============================================================================
