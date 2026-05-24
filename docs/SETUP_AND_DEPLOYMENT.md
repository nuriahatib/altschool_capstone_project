# DataTel Telecom Pipeline - Setup & Deployment Guide

**Version**: 2.0 (Enhanced with Monitoring & Error Handling)  
**Last Updated**: May 24, 2026

---

## 📋 Table of Contents

1. [Prerequisites](#prerequisites)
2. [Environment Setup](#environment-setup)
3. [Database Configuration](#database-configuration)
4. [Airflow Setup](#airflow-setup)
5. [BigQuery Configuration](#bigquery-configuration)
6. [Deployment](#deployment)
7. [Verification](#verification)
8. [Troubleshooting](#troubleshooting)
9. [Monitoring & Alerting](#monitoring--alerting)

---

## Prerequisites

### Required Software
- Python 3.8+
- PostgreSQL 12+
- Apache Airflow 2.3+
- Google Cloud SDK (for BigQuery)
- Git

### Required Accounts
- PostgreSQL database with admin access
- Google Cloud Project with BigQuery enabled
- Service account with BigQuery permissions

### Required Permissions
- PostgreSQL: CREATE TABLE, CREATE INDEX, INSERT, UPDATE, DELETE
- BigQuery: Dataset admin, Table admin
- GCS: Bucket admin (for staging)

---

## Environment Setup

### Step 1: Clone Repository

```bash
git clone https://github.com/nuriahatib/altschool_capstone_project
cd altschool_capstone_project
```

### Step 2: Create Python Virtual Environment

```bash
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
```

### Step 3: Install Dependencies

```bash
pip install --upgrade pip
pip install apache-airflow[postgres,google,slack]==2.3.0
pip install pandas numpy faker psycopg2-binary google-cloud-bigquery
```

### Step 4: Configure Environment Variables

```bash
cp .env.example .env
# Edit .env with your actual values
nano .env
```

**Key Variables to Set:**
#### Deleted mine but keeping these placeholders here for anyone following
```bash
POSTGRES_HOST=your_postgres_host
POSTGRES_PORT=5432
POSTGRES_DB=datatel_prod
POSTGRES_USER=datatel_user
POSTGRES_PASSWORD=your_secure_password

BQ_PROJECT_ID=your-gcp-project
BQ_DATASET_ID=analytics
GCS_BUCKET_NAME=your-gcs-bucket
```
---

## Database Configuration

### Step 1: Create PostgreSQL Database
#### Deleted mine from here

```bash
psql -U postgres -h localhost

CREATE DATABASE datatel_prod;
CREATE USER datatel_user WITH PASSWORD 'your_secure_password';
GRANT ALL PRIVILEGES ON DATABASE datatel_prod TO datatel_user;
```

### Step 2: Create Schemas

```bash
psql -U datatel_user -d datatel_prod -h localhost

CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS analytics;
CREATE SCHEMA IF NOT EXISTS quarantine;

GRANT ALL PRIVILEGES ON SCHEMA staging TO datatel_user;
GRANT ALL PRIVILEGES ON SCHEMA analytics TO datatel_user;
GRANT ALL PRIVILEGES ON SCHEMA quarantine TO datatel_user;
```

### Step 3: Initialize Source Tables

```bash
# Run source table DDL
psql -U datatel_user -d datatel_prod -h localhost -f sql/00_source/01_src_billing_transactions.sql
psql -U datatel_user -d datatel_prod -h localhost -f sql/00_source/02_src_network_sessions.sql
psql -U datatel_user -d datatel_prod -h localhost -f sql/00_source/03_src_customers.sql
```

### Step 4: Load Test Data

```bash
# Generate test data
python data/data_generator.py

# Load into PostgreSQL
psql -U datatel_user -d datatel_prod -h localhost -c "\COPY src_billing_transactions FROM 'src_billing_transactions.csv' WITH (FORMAT csv, HEADER true);"
psql -U datatel_user -d datatel_prod -h localhost -c "\COPY src_network_sessions FROM 'src_network_sessions.csv' WITH (FORMAT csv, HEADER true);"
psql -U datatel_user -d datatel_prod -h localhost -c "\COPY src_customers FROM 'src_customers.csv' WITH (FORMAT csv, HEADER true);"
```

---

## Airflow Setup

### Step 1: Initialize Airflow Database

```bash
export AIRFLOW_HOME=~/airflow
airflow db init
```

### Step 2: Create Airflow Admin User

```bash
airflow users create \
  --username admin \
  --firstname Admin \
  --lastname User \
  --role Admin \
  --email admin@datatel.ng \
  --password admin123
```

### Step 3: Configure Airflow Connections

#### PostgreSQL Connection

```bash
airflow connections add 'postgres_source' \
  --conn-type 'postgres' \
  --conn-host 'localhost' \
  --conn-port '5432' \
  --conn-login 'datatel_user' \
  --conn-password 'your_secure_password' \
  --conn-schema 'datatel_prod'
```

#### BigQuery Connection

```bash
# First, download service account key from GCP
# Then add connection:
airflow connections add 'google_cloud_bigquery' \
  --conn-type 'google_cloud_platform' \
  --conn-extra '{"extra__google_cloud_platform__key_path": "/path/to/service-account-key.json", "extra__google_cloud_platform__project_id": "your-gcp-project"}'
```

### Step 4: Set Airflow Variables

```bash
airflow variables set postgres_host localhost
airflow variables set postgres_port 5432
airflow variables set postgres_db datatel_prod
airflow variables set postgres_user datatel_user
airflow variables set postgres_password your_secure_password
airflow variables set bq_project_id your-gcp-project
airflow variables set bq_dataset_id analytics
airflow variables set gcs_bucket_name your-gcs-bucket
```

### Step 5: Copy DAG Files

```bash
cp dags/datatel_telecom_pipeline_v2.py ~/airflow/dags/
```

### Step 6: Start Airflow Services

```bash
# Terminal 1: Start scheduler
airflow scheduler

# Terminal 2: Start webserver
airflow webserver --port 8080
```

Access Airflow UI at `http://localhost:8080`

---

## BigQuery Configuration

### Step 1: Create BigQuery Dataset

```bash
bq mk --dataset \
  --location=US \
  --description="DataTel Analytics Warehouse" \
  your-gcp-project:analytics
```

### Step 2: Create Warehouse Table

```bash
bq mk --table \
  your-gcp-project:analytics.dw_user_analytics \
  sql/04_warehouse/01_create_dw_user_analytics.sql
```

### Step 3: Set Table Clustering

```bash
bq update \
  --clustering_fields customer_id,updated_at \
  your-gcp-project:analytics.dw_user_analytics
```

---

## Deployment

### Step 1: Verify SQL Files

```bash
# Check that all SQL files are in correct directories
ls -la sql/00_source/
ls -la sql/01_data_quality/
ls -la sql/02_staging/
ls -la sql/03_transformation/
ls -la sql/04_warehouse/
ls -la sql/05_monitoring/
```

### Step 2: Test DAG Syntax

```bash
airflow dags list
airflow dags validate datatel_telecom_pipeline_v2
```

### Step 3: Dry Run DAG

```bash
airflow dags test datatel_telecom_pipeline_v2 2025-05-24
```

### Step 4: Manual Trigger (First Run)

```bash
# Trigger DAG for specific date
airflow dags trigger datatel_telecom_pipeline_v2 \
  --exec-date 2025-05-24 \
  --conf '{"t_start": "2025-05-24"}'
```

### Step 5: Monitor Execution

```bash
# Check DAG run status
airflow dags list-runs --dag-id datatel_telecom_pipeline_v2

# Check task status
airflow tasks list datatel_telecom_pipeline_v2

# View logs
airflow logs datatel_telecom_pipeline_v2 stage_1_quality_checks 2025-05-24
```

---

## Verification

### Step 1: Verify Staging Tables

```bash
psql -U datatel_user -d datatel_prod -h localhost

SELECT COUNT(*) as billing_count FROM staging.stg_billing;
SELECT COUNT(*) as sessions_count FROM staging.stg_sessions;
SELECT COUNT(*) as customers_count FROM staging.stg_customers;
```

### Step 2: Verify Aggregation Tables

```bash
SELECT COUNT(*) as revenue_agg FROM analytics.agg_user_revenue;
SELECT COUNT(*) as usage_agg FROM analytics.agg_user_usage;
SELECT COUNT(*) as arpu_agg FROM analytics.agg_arpu;
SELECT COUNT(*) as session_dist FROM analytics.agg_session_distribution;
```

### Step 3: Verify Warehouse Table

```bash
SELECT COUNT(*) as warehouse_rows FROM analytics.dw_user_analytics;
SELECT * FROM analytics.dw_user_analytics LIMIT 5;
```

### Step 4: Verify BigQuery Table

```bash
bq query --use_legacy_sql=false '
SELECT COUNT(*) as row_count FROM `your-gcp-project.analytics.dw_user_analytics`
'
```

### Step 5: Check Data Quality

```bash
-- Check for NULL metrics
SELECT COUNT(*) FROM analytics.dw_user_analytics 
WHERE total_revenue IS NULL OR total_sessions IS NULL;

-- Check for negative values
SELECT COUNT(*) FROM analytics.dw_user_analytics 
WHERE total_revenue < 0 OR total_sessions < 0;

-- Check for stale data
SELECT COUNT(*) FROM analytics.dw_user_analytics 
WHERE updated_at < CURRENT_TIMESTAMP - INTERVAL '24 hours';
```

---

## Troubleshooting

### Issue: DAG Not Appearing in Airflow UI

**Solution:**
```bash
# Check DAG syntax
airflow dags validate datatel_telecom_pipeline_v2

# Check DAG file location
ls -la ~/airflow/dags/datatel_telecom_pipeline_v2.py

# Restart scheduler
pkill -f "airflow scheduler"
airflow scheduler
```

### Issue: PostgreSQL Connection Failed

**Solution:**
```bash
# Test connection
psql -U datatel_user -d datatel_prod -h localhost -c "SELECT 1;"

# Check Airflow connection
airflow connections test postgres_source

# Verify credentials in .env
cat .env | grep POSTGRES
```

### Issue: BigQuery Permission Denied

**Solution:**
```bash
# Verify service account has BigQuery permissions
gcloud projects get-iam-policy your-gcp-project \
  --flatten="bindings[].members" \
  --filter="bindings.members:serviceAccount:*"

# Grant BigQuery permissions
gcloud projects add-iam-policy-binding your-gcp-project \
  --member=serviceAccount:your-sa@your-gcp-project.iam.gserviceaccount.com \
  --role=roles/bigquery.admin
```

### Issue: Task Timeout

**Solution:**
```bash
# Increase execution timeout in DAG
default_args = {
    'execution_timeout': datetime.timedelta(hours=3),
}

# Or increase specific task timeout
task = PostgresOperator(
    task_id='task_name',
    execution_timeout=datetime.timedelta(hours=2),
)
```

### Issue: Late Data Not Detected

**Solution:**
```bash
# Check monitoring query
SELECT * FROM sql/05_monitoring/01_check_late_arrivals.sql;

# Verify loaded_at timestamp is being set
SELECT MAX(loaded_at) FROM src_billing_transactions;

# Check if data is actually late
SELECT COUNT(*) FROM src_billing_transactions 
WHERE CAST(transaction_date AS DATE) < CAST(loaded_at AS DATE);
```

---

## Monitoring & Alerting

### Step 1: Set Up Slack Alerts

```bash
# Get Slack webhook URL from your workspace
# https://api.slack.com/messaging/webhooks

# Set Airflow variable
airflow variables set slack_webhook_url https://hooks.slack.com/services/YOUR/WEBHOOK/URL
```

### Step 2: Configure Email Alerts

```bash
# Update Airflow config
# ~/airflow/airflow.cfg

[email]
email_backend = airflow.providers.smtp.utils.send_email_smtp

[smtp]
smtp_host = smtp.gmail.com
smtp_port = 587
smtp_user = your-email@gmail.com
smtp_password = your-app-password
smtp_mail_from = airflow@datatel.ng
```

### Step 3: Create Monitoring Dashboard

```bash
# Query warehouse for monitoring metrics
SELECT 
    CURRENT_DATE as report_date,
    COUNT(*) as total_customers,
    SUM(total_revenue) as total_revenue,
    AVG(arpu) as avg_arpu,
    COUNT(CASE WHEN total_sessions > 0 THEN 1 END) as active_customers,
    MAX(updated_at) as last_update
FROM analytics.dw_user_analytics;
```

### Step 4: Set Up SLA Monitoring

```bash
# Run daily at 06:00 AM UTC
SELECT * FROM sql/05_monitoring/02_check_data_freshness.sql;

# Alert if data is stale
SELECT * FROM sql/05_monitoring/01_check_late_arrivals.sql;
```

---

## Production Checklist

- [ ] All SQL files organized in correct directories
- [ ] PostgreSQL database created and schemas initialized
- [ ] Airflow connections configured (postgres_source, google_cloud_bigquery)
- [ ] Airflow variables set (all environment values)
- [ ] BigQuery dataset and tables created
- [ ] Service account key configured for BigQuery
- [ ] DAG syntax validated
- [ ] First DAG run successful
- [ ] Staging tables populated
- [ ] Aggregation tables populated
- [ ] Warehouse table populated
- [ ] Monitoring queries working
- [ ] Slack/Email alerts configured
- [ ] Documentation updated
- [ ] Team trained on operations

---