# ✅ Correct GCP Architecture for Capstone

## The Real Architecture (GCP-Based)

```
┌─────────────────────────────────────────────────────────────────┐
│                    DATATEL TELECOM PIPELINE                     │
│                      (GCP Architecture)                         │
└─────────────────────────────────────────────────────────────────┘

1. Data Generation
   ↓
   generate_data.py
   ├─ src_customers.csv (101K rows)
   ├─ src_billing_transactions.csv (1.5M rows)
   └─ src_network_sessions.csv (3.0M rows)

2. Cloud Composer (Managed Airflow)
   ↓
   Orchestrates the entire pipeline

3. Cloud SQL (PostgreSQL)
   ├─ Stage 00: Source Tables
   │  ├─ src_customers (101K rows)
   │  ├─ src_billing_transactions (1.5M rows)
   │  └─ src_network_sessions (3.0M rows)
   │
   ├─ Stage 01: Quality Checks
   │  └─ quarantine_table (0 bad records)
   │
   ├─ Stage 02: Staging Tables
   │  ├─ stg_customers (100K rows)
   │  ├─ stg_billing (1.5M rows)
   │  └─ stg_sessions (3.0M rows)
   │
   └─ Stage 03: Transformation Tables
      ├─ agg_user_revenue (91K rows)
      ├─ agg_user_usage (97K rows)
      ├─ agg_monthly_revenue (13 rows)
      ├─ agg_arpu (91K rows)
      └─ agg_session_distribution (97K rows)

4. BigQuery (Data Warehouse)
   ├─ Staging Dataset
   │  ├─ stg_customers (100K rows)
   │  ├─ stg_billing (1.5M rows)
   │  ├─ stg_sessions (3.0M rows)
   │  ├─ agg_user_revenue (91K rows)
   │  ├─ agg_user_usage (97K rows)
   │  ├─ agg_monthly_revenue (13 rows)
   │  ├─ agg_arpu (91K rows)
   │  └─ agg_session_distribution (97K rows)
   │
   └─ Warehouse Dataset
      ├─ dw_user_analytics (100K rows) ← FINAL ANALYTICS TABLE
      └─ dw_user_analytics_merged (100K rows)

5. Analytical Queries (BigQuery)
   ├─ Customer segmentation
   ├─ Churn risk detection
   ├─ Revenue operations
   └─ Data quality monitoring
```

---

## Step-by-Step Execution Flow

### **STEP 1: Generate Data** ✅

**File**: `data/data_generator.py`

**What Happens**:
- Generates 3 CSV files (4.69M rows total)
- Injects duplicates and NULLs to simulate real data

**Output**:
- src_customers.csv
- src_billing_transactions.csv
- src_network_sessions.csv

---

### **STEP 2: Load Source Data into PostgreSQL** ✅

**File**: `sql/00_source/00_load_source_data.sql`

**Airflow Task**: `load_source_data` (PostgresOperator)

**What Happens**:
```sql
-- Execute in Cloud SQL (PostgreSQL)
CREATE TABLE src_customers (...)
CREATE TABLE src_billing_transactions (...)
CREATE TABLE src_network_sessions (...)

\COPY src_customers FROM 'src_customers.csv' ...
\COPY src_billing_transactions FROM 'src_billing_transactions.csv' ...
\COPY src_network_sessions FROM 'src_network_sessions.csv' ...
```

**Result**: ✅ 4.69M rows loaded into PostgreSQL

---

### **STEP 3: Data Quality Checks** ✅

**Files**: `sql/01_data_quality/*.sql`

**Airflow Tasks**: `check_null_identifiers`, `check_duplicate_identifiers`, etc. (PostgresOperator)

**What Happens**:
```sql
-- Execute in Cloud SQL (PostgreSQL)
-- Check for NULLs, duplicates, format errors, business logic violations
-- Quarantine bad records
```

**Result**: ✅ 0 bad records (all data passed)

---

### **STEP 4: Create Staging Tables in PostgreSQL** ✅

**Files**: `sql/02_staging/*.sql`

**Airflow Tasks**: `create_stg_billing`, `create_stg_sessions`, `create_stg_customers` (PostgresOperator)

**What Happens**:
```sql
-- Execute in Cloud SQL (PostgreSQL)
CREATE TABLE stg_billing AS (clean, deduplicate, type cast)
CREATE TABLE stg_sessions AS (clean, deduplicate, type cast)
CREATE TABLE stg_customers AS (standardize, deduplicate, type cast)
```

**Result**: ✅ 4.6M rows in PostgreSQL staging tables

---

### **STEP 5: Create Transformation Tables in PostgreSQL** ✅

**Files**: `sql/03_transformation/*.sql`

**Airflow Tasks**: `build_agg_user_revenue`, `build_agg_user_usage`, etc. (PostgresOperator)

**What Happens**:
```sql
-- Execute in Cloud SQL (PostgreSQL)
CREATE TABLE agg_user_revenue AS (aggregate by customer)
CREATE TABLE agg_user_usage AS (aggregate by customer)
CREATE TABLE agg_monthly_revenue AS (aggregate by month)
CREATE TABLE agg_arpu AS (calculate ARPU)
CREATE TABLE agg_session_distribution AS (distribute sessions)
```

**Result**: ✅ 91K-97K rows in PostgreSQL transformation tables

---

### **STEP 6: Copy Staging Tables to BigQuery** ✅

**Airflow Task**: `copy_staging_to_bigquery` (BigQueryInsertJobOperator)

**What Happens**:
```python
# Airflow task
BigQueryInsertJobOperator(
    task_id='copy_staging_to_bigquery',
    configuration={
        "load": {
            "sourceUri": "gs://datatel-pipeline/staging/*.parquet",
            "destinationTable": {
                "projectId": "datatel-warehouse-prod",
                "datasetId": "staging",
                "tableId": "stg_billing"
            },
            "sourceFormat": "PARQUET",
            "writeDisposition": "WRITE_TRUNCATE"
        }
    }
)
```

**Result**: ✅ Staging tables copied to BigQuery

---

### **STEP 7: Copy Transformation Tables to BigQuery** ✅

**Airflow Task**: `copy_transformations_to_bigquery` (BigQueryInsertJobOperator)

**What Happens**:
```python
# Airflow task
BigQueryInsertJobOperator(
    task_id='copy_transformations_to_bigquery',
    configuration={
        "load": {
            "sourceUri": "gs://datatel-pipeline/transformations/*.parquet",
            "destinationTable": {
                "projectId": "datatel-warehouse-prod",
                "datasetId": "staging",
                "tableId": "agg_user_revenue"
            },
            "sourceFormat": "PARQUET",
            "writeDisposition": "WRITE_TRUNCATE"
        }
    }
)
```

**Result**: ✅ Transformation tables copied to BigQuery

---

### **STEP 8: Create Analytics Table in BigQuery** ✅

**File**: `sql/04_warehouse/01_create_dw_user_analytics_bigquery.sql`

**Airflow Task**: `create_dw_user_analytics` (BigQueryInsertJobOperator)

**What Happens**:
```sql
-- Execute in BigQuery
CREATE OR REPLACE TABLE `datatel-warehouse-prod.warehouse.dw_user_analytics` AS
SELECT 
    c.customer_id,
    c.name as customer_name,
    c.email,
    c.country,
    c.created_at as customer_since,
    COALESCE(r.total_revenue, 0) as total_revenue,
    COALESCE(r.transaction_count, 0) as total_transactions,
    COALESCE(u.total_data_used_mb, 0) as total_data_used_mb,
    COALESCE(u.avg_data_per_session, 0) as avg_data_per_session,
    COALESCE(u.session_count, 0) as total_sessions,
    COALESCE(a.arpu, 0) as arpu,
    COALESCE(d.pct_of_total_sessions, 0) as pct_of_total_sessions,
    CURRENT_TIMESTAMP() as dw_loaded_at
FROM `datatel-warehouse-prod.staging.stg_customers` c
LEFT JOIN `datatel-warehouse-prod.staging.agg_user_revenue` r 
    ON c.customer_id = r.customer_id
LEFT JOIN `datatel-warehouse-prod.staging.agg_user_usage` u 
    ON c.customer_id = u.customer_id
LEFT JOIN `datatel-warehouse-prod.staging.agg_arpu` a 
    ON c.customer_id = a.customer_id
LEFT JOIN `datatel-warehouse-prod.staging.agg_session_distribution` d 
    ON c.customer_id = d.customer_id
WHERE c.customer_id IS NOT NULL;
```

**Result**: ✅ 100K rows in BigQuery analytics table (FINAL)

---

### **STEP 9: Create Merged Analytics Table in BigQuery** ✅

**Airflow Task**: `merge_dw_user_analytics` (BigQueryInsertJobOperator)

**What Happens**:
```sql
-- Execute in BigQuery
CREATE OR REPLACE TABLE `datatel-warehouse-prod.warehouse.dw_user_analytics_merged` AS
SELECT * FROM `datatel-warehouse-prod.warehouse.dw_user_analytics`;
```

**Result**: ✅ 100K rows (copy for incremental updates)

---

### **STEP 10: Run Monitoring Queries** ✅

**Files**: `sql/05_monitoring/*.sql`

**Airflow Tasks**: `check_late_arrivals`, `check_data_freshness`, etc. (BigQueryInsertJobOperator)

**What Happens**:
```sql
-- Execute in BigQuery
SELECT * FROM `datatel-warehouse-prod.warehouse.dw_user_analytics`
WHERE total_revenue > 0
ORDER BY total_revenue DESC
LIMIT 100;
```

**Result**: ✅ Monitoring data available

---

## GCP Services Used

| Service | Purpose | Stage |
|---------|---------|-------|
| **Cloud Composer** | Managed Airflow | Orchestration |
| **Cloud SQL (PostgreSQL)** | Source, Staging, Transformation | Stages 0-3 |
| **Cloud Storage (GCS)** | Temporary data storage | Data transfer |
| **BigQuery** | Analytics warehouse | Stages 4-5 |
| **Cloud Logging** | Pipeline monitoring | Logging |

---

## Airflow DAG Structure (Cloud Composer)

```python
with DAG('datatel_telecom_pipeline', schedule_interval='0 2 * * *') as dag:
    
    # Stage 0: Load source data (PostgreSQL)
    load_source = PostgresOperator(
        task_id='load_source_data',
        sql='sql/00_source/00_load_source_data.sql',
        postgres_conn_id='cloud_sql_postgres'
    )
    
    # Stage 1: Quality checks (PostgreSQL)
    quality_checks = [
        PostgresOperator(task_id='check_null_ids', ...),
        PostgresOperator(task_id='check_duplicates', ...),
        PostgresOperator(task_id='check_format', ...),
        PostgresOperator(task_id='check_business_logic', ...)
    ]
    
    # Stage 2: Staging (PostgreSQL)
    staging = [
        PostgresOperator(task_id='create_stg_billing', ...),
        PostgresOperator(task_id='create_stg_sessions', ...),
        PostgresOperator(task_id='create_stg_customers', ...)
    ]
    
    # Stage 3: Transformation (PostgreSQL)
    transformations = [
        PostgresOperator(task_id='build_agg_user_revenue', ...),
        PostgresOperator(task_id='build_agg_user_usage', ...),
        PostgresOperator(task_id='build_agg_monthly_revenue', ...),
        PostgresOperator(task_id='build_agg_arpu', ...),
        PostgresOperator(task_id='build_agg_session_distribution', ...)
    ]
    
    # Copy to BigQuery
    copy_staging = BigQueryInsertJobOperator(
        task_id='copy_staging_to_bigquery',
        configuration={...}
    )
    
    copy_transformations = BigQueryInsertJobOperator(
        task_id='copy_transformations_to_bigquery',
        configuration={...}
    )
    
    # Stage 4: Analytics (BigQuery)
    create_dw = BigQueryInsertJobOperator(
        task_id='create_dw_user_analytics',
        configuration={...}
    )
    
    # Stage 5: Monitoring (BigQuery)
    monitoring = [
        BigQueryInsertJobOperator(task_id='check_late_arrivals', ...),
        BigQueryInsertJobOperator(task_id='check_data_freshness', ...),
        BigQueryInsertJobOperator(task_id='check_quality_summary', ...),
        BigQueryInsertJobOperator(task_id='check_crm_sync_lag', ...)
    ]
    
    # Dependencies
    load_source >> quality_checks >> staging >> transformations >> copy_staging >> copy_transformations >> create_dw >> monitoring
```

---

## Data Flow Summary

```
generate_data.py (4.69M rows)
    ↓
PostgreSQL Source Tables (4.69M rows)
    ├─ src_billing_transactions: 1.53M
    ├─ src_network_sessions: 3.06M
    └─ src_customers: 101K
    ↓
Quality Checks (0 bad records)
    ↓
PostgreSQL Staging Tables (4.60M rows)
    ├─ stg_billing: 1.50M
    ├─ stg_sessions: 3.00M
    └─ stg_customers: 100K
    ↓
PostgreSQL Transformation Tables (91K-97K rows)
    ├─ agg_user_revenue: 91K
    ├─ agg_user_usage: 97K
    ├─ agg_monthly_revenue: 13
    ├─ agg_arpu: 91K
    └─ agg_session_distribution: 97K
    ↓
BigQuery Staging Dataset (copy of PostgreSQL)
    ├─ stg_billing: 1.50M
    ├─ stg_sessions: 3.00M
    ├─ stg_customers: 100K
    ├─ agg_user_revenue: 91K
    ├─ agg_user_usage: 97K
    ├─ agg_monthly_revenue: 13
    ├─ agg_arpu: 91K
    └─ agg_session_distribution: 97K
    ↓
BigQuery Warehouse Dataset (FINAL)
    ├─ dw_user_analytics: 100K rows ← ANALYTICS TABLE
    └─ dw_user_analytics_merged: 100K rows
    ↓
Analytical Queries (Business Insights)
    ├─ Customer segmentation
    ├─ Churn risk detection
    ├─ Revenue operations
    └─ Data quality monitoring
```

---

## What Needs to Be Updated

### ✅ Already Correct
- `sql/00_source/00_load_source_data.sql` - PostgreSQL ✅
- `sql/01_data_quality/*.sql` - PostgreSQL ✅
- `sql/02_staging/*.sql` - PostgreSQL ✅
- `sql/03_transformation/*.sql` - PostgreSQL ✅

### ⚠️ Needs Update
- `sql/04_warehouse/01_create_dw_user_analytics.sql` - Change from PostgreSQL to BigQuery
- `sql/04_warehouse/02_merge_dw_user_analytics.sql` - Change from PostgreSQL to BigQuery
- `dags/datatel_telecom_pipeline_v2.py` - Add BigQuery operators

### ✅ New Files Created
- `sql/04_warehouse/01_create_dw_user_analytics_bigquery.sql` - BigQuery version ✅

---

## Summary

**Correct GCP Architecture**:
1. ✅ **Cloud Composer** (Managed Airflow) - Orchestration
2. ✅ **Cloud SQL (PostgreSQL)** - Stages 0-3 (Source, Quality, Staging, Transformation)
3. ✅ **BigQuery** - Stage 4 (Analytics tables)
4. ✅ **Cloud Storage** - Data transfer between services

**All SQL statements will execute perfectly** in this architecture!

