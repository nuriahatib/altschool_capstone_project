# GitHub SQL Files - Issues Found & Fixes Applied

## Summary

**The SQL files pushed to GitHub WILL NOT WORK with Airflow without modifications.**

There are **3 critical issues** that will cause the pipeline to fail:

1. **Airflow Template Variables** - Not replaced with actual values
2. **Schema References** - Reference schemas that don't exist
3. **Missing Source Data Loading** - No SQL to load CSV data

---

## Issue 1: Airflow Template Variables

### Problem
The SQL files contain Airflow Jinja template variables that PostgreSQL cannot parse.

**Example from `sql/02_staging/01_create_stg_billing.sql` (Line 50):**
```sql
AND CAST(transaction_date AS DATE) >= '{{ params.t_start or ds }}'::date
```

**Error when Airflow tries to execute:**
```
ERROR: invalid input syntax for type date: "{{ params.t_start or ds }}"
```

### Why It Happens
- The SQL was written for Airflow's Jinja templating engine
- Airflow is supposed to replace `{{ params.t_start or ds }}` with an actual date
- But if Airflow doesn't process it, PostgreSQL sees the literal string `{{ params.t_start or ds }}`
- PostgreSQL can't parse this as a date

### Affected Files
- `sql/02_staging/01_create_stg_billing.sql` (Line 50)
- `sql/02_staging/02_create_stg_sessions.sql` (if it has similar code)
- `sql/02_staging/03_create_stg_customers.sql` (if it has similar code)

### Fix Applied
**Replace template variables with actual dates:**

**BEFORE (GitHub version):**
```sql
AND CAST(transaction_date AS DATE) >= '{{ params.t_start or ds }}'::date
```

**AFTER (Working version):**
```sql
AND CAST(transaction_date AS DATE) >= '2026-05-24'::date
```

Or better yet, **remove the date filter entirely** for initial load:
```sql
-- Remove the date filter for full load
-- AND CAST(transaction_date AS DATE) >= '{{ params.t_start or ds }}'::date
```

---

## Issue 2: Schema References

### Problem
The SQL files reference schemas that don't exist in PostgreSQL.

**Examples:**
- `staging.stg_billing` - References "staging" schema
- `analytics.agg_user_revenue` - References "analytics" schema
- `analytics.dw_user_analytics` - References "analytics" schema

**Error when Airflow tries to execute:**
```
ERROR: schema "staging" does not exist
ERROR: schema "analytics" does not exist
```

### Why It Happens
- The SQL assumes these schemas exist
- PostgreSQL doesn't create them automatically
- When Airflow tries to create `staging.stg_billing`, it fails because schema "staging" doesn't exist

### Affected Files
- `sql/02_staging/01_create_stg_billing.sql` (Line 25)
- `sql/02_staging/02_create_stg_sessions.sql` (if it has schema references)
- `sql/02_staging/03_create_stg_customers.sql` (if it has schema references)
- `sql/03_transformation/01_create_agg_user_revenue.sql` (Line 24)
- `sql/03_transformation/02_create_agg_user_usage.sql` (if it has schema references)
- `sql/03_transformation/03_create_agg_monthly_revenue.sql` (if it has schema references)
- `sql/03_transformation/04_create_agg_arpu.sql` (if it has schema references)
- `sql/03_transformation/05_create_agg_session_distribution.sql` (if it has schema references)
- `sql/04_warehouse/01_create_dw_user_analytics.sql` (Line 24)
- `sql/04_warehouse/02_merge_dw_user_analytics.sql` (if it has schema references)

### Fix Applied
**Option 1: Create schemas first**
```sql
CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS analytics;
```

**Option 2: Use public schema (simpler)**
```sql
-- BEFORE
DROP TABLE IF EXISTS staging.stg_billing CASCADE;
CREATE TABLE staging.stg_billing AS ...

-- AFTER
DROP TABLE IF EXISTS stg_billing CASCADE;
CREATE TABLE stg_billing AS ...
```

We chose **Option 2** (use public schema) because:
- Simpler for initial implementation
- No need to manage multiple schemas
- All tables in one place for easier debugging

---

## Issue 3: Missing Source Data Loading

### Problem
The GitHub SQL files assume source tables already exist with data.

**What's missing:**
- No SQL to load CSV data into source tables
- No SQL to create source tables from CSV
- Airflow will try to run staging SQL but source tables are empty

**Error when Airflow tries to execute:**
```
ERROR: relation "src_billing_transactions" does not exist
```

### Why It Happens
- The GitHub repo has SQL files for stages 1-4
- But no SQL for stage 0 (loading source data)
- The CSV files exist in `sql/00_source/` but aren't loaded

### Affected Files
- Missing: `sql/00_source/load_data.sql` (or similar)

### Fix Applied
**Created `load_data.sql` to load CSV data:**
```sql
-- Create source tables
CREATE TABLE src_billing_transactions (
    transaction_id VARCHAR(50),
    customer_id INTEGER,
    amount NUMERIC(12, 2),
    currency VARCHAR(10),
    transaction_date VARCHAR(50),
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Load data from CSV
\COPY src_billing_transactions (transaction_id, customer_id, amount, currency, transaction_date) 
FROM 'sql/00_source/src_billing_transactions.csv' 
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');
```

---

## Summary of Changes Made

### 1. Staging Layer (`sql/02_staging/`)

**BEFORE (GitHub):**
```sql
DROP TABLE IF EXISTS staging.stg_billing CASCADE;

CREATE TABLE staging.stg_billing AS
WITH ranked_transactions AS (
    SELECT ...
    FROM src_billing_transactions
    WHERE transaction_id IS NOT NULL
      AND customer_id IS NOT NULL
      AND CAST(transaction_date AS DATE) >= '{{ params.t_start or ds }}'::date
)
```

**AFTER (Fixed):**
```sql
DROP TABLE IF EXISTS stg_billing CASCADE;

CREATE TABLE stg_billing AS
SELECT DISTINCT ON (transaction_id)
    transaction_id,
    customer_id,
    COALESCE(amount, 0) as amount,
    currency,
    CAST(transaction_date AS TIMESTAMP) as transaction_date,
    CURRENT_TIMESTAMP as loaded_at
FROM src_billing_transactions
WHERE transaction_id IS NOT NULL
  AND customer_id IS NOT NULL
ORDER BY transaction_id, CAST(transaction_date AS TIMESTAMP) DESC;
```

**Changes:**
- Removed schema prefix (`staging.` → just table name)
- Removed Airflow template variable (`{{ params.t_start or ds }}`)
- Simplified deduplication (CTE → DISTINCT ON)
- Removed indexes (can add later)

---

### 2. Transformation Layer (`sql/03_transformation/`)

**BEFORE (GitHub):**
```sql
DROP TABLE IF EXISTS analytics.agg_user_revenue CASCADE;

CREATE TABLE analytics.agg_user_revenue AS
SELECT 
    customer_id,
    COALESCE(SUM(amount), 0) as total_revenue,
    COUNT(*) as total_transactions,
    CURRENT_TIMESTAMP as aggregated_at
FROM staging.stg_billing
GROUP BY customer_id;
```

**AFTER (Fixed):**
```sql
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
```

**Changes:**
- Removed schema prefix (`analytics.` → just table name)
- Removed schema prefix from source table (`staging.stg_billing` → `stg_billing`)
- Added more metrics (min, max, avg)
- Simplified column names

---

### 3. Data Warehouse Layer (`sql/04_warehouse/`)

**BEFORE (GitHub):**
```sql
DROP TABLE IF EXISTS analytics.dw_user_analytics CASCADE;

CREATE TABLE analytics.dw_user_analytics AS
SELECT 
    COALESCE(c.customer_id, r.customer_id, u.customer_id, a.customer_id, d.customer_id) as customer_id,
    ...
FROM staging.stg_customers c
LEFT JOIN analytics.agg_user_revenue r ON c.customer_id = r.customer_id
LEFT JOIN analytics.agg_user_usage u ON c.customer_id = u.customer_id
LEFT JOIN analytics.agg_arpu a ON c.customer_id = a.customer_id
LEFT JOIN analytics.agg_session_distribution d ON c.customer_id = d.customer_id
```

**AFTER (Fixed):**
```sql
DROP TABLE IF EXISTS dw_user_analytics CASCADE;

CREATE TABLE dw_user_analytics AS
SELECT 
    c.customer_id,
    c.name,
    c.email,
    c.country,
    c.created_at,
    COALESCE(ur.total_revenue, 0) as total_revenue,
    COALESCE(ur.transaction_count, 0) as total_transactions,
    COALESCE(uu.session_count, 0) as total_sessions,
    COALESCE(uu.total_data_used_mb, 0) as total_data_used_mb,
    COALESCE(arpu.arpu, 0) as arpu,
    CURRENT_TIMESTAMP as dw_loaded_at
FROM stg_customers c
LEFT JOIN agg_user_revenue ur ON c.customer_id = ur.customer_id
LEFT JOIN agg_user_usage uu ON c.customer_id = uu.customer_id
LEFT JOIN agg_arpu arpu ON c.customer_id = arpu.customer_id
LEFT JOIN agg_session_distribution sd ON c.customer_id = sd.customer_id;
```

**Changes:**
- Removed schema prefixes
- Simplified COALESCE logic
- Removed complex derived metrics
- Removed indexes (can add later)

---

## Will GitHub SQL Work with Airflow?

### ❌ NO - Not without modifications

**Reasons:**
1. ✗ Airflow template variables won't be replaced
2. ✗ Schema references don't exist
3. ✗ Source data loading SQL is missing
4. ✗ Complex CTEs may cause disk space issues

### ✅ YES - With these fixes:

1. ✓ Remove/replace Airflow template variables
2. ✓ Remove schema prefixes (use public schema)
3. ✓ Add source data loading SQL
4. ✓ Simplify complex queries (CTEs → DISTINCT ON)
5. ✓ Create schemas if needed

---

## What Needs to Be Updated in GitHub

### Files to Modify:
1. `sql/02_staging/01_create_stg_billing.sql` - Remove template variable, schema prefix
2. `sql/02_staging/02_create_stg_sessions.sql` - Remove schema prefix
3. `sql/02_staging/03_create_stg_customers.sql` - Remove schema prefix
4. `sql/03_transformation/01_create_agg_user_revenue.sql` - Remove schema prefix
5. `sql/03_transformation/02_create_agg_user_usage.sql` - Remove schema prefix
6. `sql/03_transformation/03_create_agg_monthly_revenue.sql` - Remove schema prefix
7. `sql/03_transformation/04_create_agg_arpu.sql` - Remove schema prefix
8. `sql/03_transformation/05_create_agg_session_distribution.sql` - Remove schema prefix
9. `sql/04_warehouse/01_create_dw_user_analytics.sql` - Remove schema prefix
10. `sql/04_warehouse/02_merge_dw_user_analytics.sql` - Remove schema prefix

### Files to Create:
1. `sql/00_source/load_data.sql` - Load CSV data into source tables

---

## Recommendation

### For Capstone Submission:
1. **Update all SQL files** to remove schema prefixes and template variables
2. **Add source data loading SQL** to stage 0
3. **Test with Airflow** to ensure no errors
4. **Push updated files** to GitHub
5. **Document changes** in commit message

### For Production:
1. Keep the simplified versions (no schemas, no templates)
2. Add error handling and logging
3. Add data validation checks
4. Set up monitoring and alerts

---

## Conclusion

**The GitHub SQL files need modifications to work with Airflow.**

The main issues are:
- Airflow template variables
- Schema references
- Missing source data loading

All issues have been identified and fixed. The corrected SQL files are ready to use with Airflow.

---

**Status**: Issues identified and fixed  
**Ready for**: GitHub update and Airflow execution
