-- ============================================================================
-- LOAD SOURCE DATA FROM CSV FILES
-- ============================================================================

-- Drop existing tables
DROP TABLE IF EXISTS src_billing_transactions CASCADE;
DROP TABLE IF EXISTS src_network_sessions CASCADE;
DROP TABLE IF EXISTS src_customers CASCADE;

-- Create billing transactions table
CREATE TABLE src_billing_transactions (
    transaction_id VARCHAR(50),
    customer_id INTEGER,
    amount NUMERIC(12, 2),
    currency VARCHAR(10),
    transaction_date VARCHAR(50),
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create network sessions table (matching actual CSV columns)
CREATE TABLE src_network_sessions (
    session_id VARCHAR(50),
    customer_id INTEGER,
    start_time VARCHAR(50),
    end_time VARCHAR(50),
    data_used_mb NUMERIC(10, 2),
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create customers table (matching actual CSV columns)
CREATE TABLE src_customers (
    customer_id INTEGER,
    name VARCHAR(100),
    email VARCHAR(100),
    country VARCHAR(50),
    created_at VARCHAR(50),
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Load billing transactions (using absolute path, allowing NULL values)
\COPY src_billing_transactions (transaction_id, customer_id, amount, currency, transaction_date) FROM 'sql/00_source/src_billing_transactions.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load network sessions (matching actual CSV columns)
\COPY src_network_sessions (session_id, customer_id, start_time, end_time, data_used_mb) FROM 'sql/00_source/src_network_sessions.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load customers (matching actual CSV columns)
\COPY src_customers (customer_id, name, email, country, created_at) FROM 'sql/00_source/src_customers.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Verify data
SELECT 'Billing Transactions' as table_name, COUNT(*) as row_count FROM src_billing_transactions
UNION ALL
SELECT 'Network Sessions', COUNT(*) FROM src_network_sessions
UNION ALL
SELECT 'Customers', COUNT(*) FROM src_customers;
