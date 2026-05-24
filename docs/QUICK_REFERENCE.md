# DataTel Telecom Pipeline - Quick Reference Guide

**For**: Data Engineers, Operations Team, DevOps  
**Version**: 4.0  
**Last Updated**: May 24, 2026
---

## Quick Start

### First Time Setup (5 minutes)
```bash
# 1. Clone repo
git clone https://github.com/nuriahatib/altschool_capstone_project
cd altschool_capstone_project

# 2. Create environment
python3 -m venv venv
source venv/bin/activate

# 3. Install dependencies
pip install apache-airflow[postgres,google,slack]==2.3.0

# 4. Configure
cp .env.example .env
nano .env  # Fill in your values

# 5. Initialize Airflow
export AIRFLOW_HOME=~/airflow
airflow db init
airflow users create --username admin --role Admin --email admin@datatel.ng

# 6. Add connections
airflow connections add 'postgres_source' --conn-type 'postgres' ...
airflow connections add 'google_cloud_bigquery' --conn-type 'google_cloud_platform' ...

# 7. Start services
airflow scheduler &
airflow webserver --port 8080
```
---

## Directory Structure

```
portfolio_project/
├── sql/                          # All SQL files (organized by stage)
│   ├── 00_source/               # Source table DDLs
│   ├── 01_data_quality/         # Quality checks (5 files)
│   ├── 02_staging/              # Staging tables (3 files)
│   ├── 03_transformation/       # Aggregations (6 files)
│   ├── 04_warehouse/            # Warehouse tables (2 files)
│   └── 05_monitoring/           # Monitoring queries (4 files)
├── dags/
│   ├── datatel_telecom_pipeline.py      # Original DAG
│   └── datatel_telecom_pipeline_v2.py   # Enhanced DAG (recommended)
├── data/
│   ├── data_generator.py        # Generate test data
│   └── README.md
├── .env.example                 # Configuration template
├── README.md                    # Project overview
├── CAPSTONE_SUBMISSION.md       # Discussion answers
├── SETUP_AND_DEPLOYMENT.md      # Deployment guide
├── REVIEW_AND_OPTIMIZATION.md   # Review findings
├── IMPLEMENTATION_SUMMARY.md    # Changes summary
└── QUICK_REFERENCE.md          # This file
```
---

## Common Commands

### Airflow Commands
```bash
# List DAGs
airflow dags list

# Validate DAG
airflow dags validate datatel_telecom_pipeline_v2

# Trigger DAG
airflow dags trigger datatel_telecom_pipeline_v2

# View logs
airflow logs datatel_telecom_pipeline_v2 stage_1_quality_checks 2025-05-24

# List tasks
airflow tasks list datatel_telecom_pipeline_v2

# Test DAG
airflow dags test datatel_telecom_pipeline_v2 2025-05-24
```

### PostgreSQL Commands
```bash
# Connect to database
psql -U datatel_user -d datatel_prod -h localhost

# Check staging tables
SELECT COUNT(*) FROM staging.stg_billing;
SELECT COUNT(*) FROM staging.stg_sessions;
SELECT COUNT(*) FROM staging.stg_customers;

# Check aggregations
SELECT COUNT(*) FROM analytics.agg_user_revenue;
SELECT COUNT(*) FROM analytics.agg_arpu;

# Check warehouse
SELECT COUNT(*) FROM analytics.dw_user_analytics;

# Check quarantine
SELECT * FROM quarantine_table WHERE detected_at > NOW() - INTERVAL '1 day';
```

### BigQuery Commands
```bash
# List datasets
bq ls

# List tables
bq ls your-gcp-project:analytics

# Query warehouse
bq query --use_legacy_sql=false 'SELECT COUNT(*) FROM `your-gcp-project.analytics.dw_user_analytics`'

# Check table schema
bq show your-gcp-project:analytics.dw_user_analytics
```
---

## Pipeline Stages

### Stage 1: Data Quality Checks
**Files**: `sql/01_data_quality/01-05_*.sql`  
**Purpose**: Validate source data before loading  
**Checks**:
- NULL primary identifiers
- Duplicate IDs from retries
- Invalid date formats
- Business logic violations (inverted timestamps, negative amounts)

**Action**: Quarantine bad records, alert if >1% of volume

### Stage 2: Staging Layer
**Files**: `sql/02_staging/01-03_*.sql`  
**Purpose**: Clean, type, deduplicate source data  
**Tables**:
- `stg_billing` - Deduplicated transactions
- `stg_sessions` - Sessions with calculated duration
- `stg_customers` - Standardized customer master

**Strategy**: Incremental for billing/sessions, full refresh for customers

### Stage 3: Transformation
**Files**: `sql/03_transformation/01-05_*.sql`  
**Purpose**: Build focused aggregation tables  
**Tables**:
- `agg_user_revenue` - Total revenue per customer
- `agg_user_usage` - Data consumption per customer
- `agg_monthly_revenue` - Revenue by month
- `agg_arpu` - Average revenue per user
- `agg_session_distribution` - Session length buckets

**Strategy**: Daily full rebuild from staging

### Stage 4: Warehouse
**Files**: `sql/04_warehouse/01-02_*.sql`  
**Purpose**: Unified analytics table  
**Table**: `dw_user_analytics` - Single wide table for dashboards  
**Strategy**: MERGE (upsert) for idempotent writes

### Stage 5: Monitoring
**Files**: `sql/05_monitoring/01-04_*.sql`  
**Purpose**: Operational health checks  
**Checks**:
- Late-arriving data (>6 hours)
- Data freshness SLA
- Quality summary
- CRM sync lag

**Action**: Alert if thresholds exceeded

---

## Common Issues & Fixes

### DAG Not Appearing
```bash
# Check syntax
airflow dags validate datatel_telecom_pipeline_v2

# Check file location
ls -la ~/airflow/dags/datatel_telecom_pipeline_v2.py

# Restart scheduler
pkill -f "airflow scheduler"
airflow scheduler
```

### PostgreSQL Connection Failed
```bash
# Test connection
psql -U datatel_user -d datatel_prod -h localhost -c "SELECT 1;"

# Check Airflow connection
airflow connections test postgres_source

# Verify credentials
cat .env | grep POSTGRES
```

### BigQuery Permission Denied
```bash
# Check service account permissions
gcloud projects get-iam-policy your-gcp-project

# Grant BigQuery admin role
gcloud projects add-iam-policy-binding your-gcp-project \
  --member=serviceAccount:your-sa@your-gcp-project.iam.gserviceaccount.com \
  --role=roles/bigquery.admin
```

### Task Timeout
```bash
# Increase timeout in DAG
default_args = {
    'execution_timeout': datetime.timedelta(hours=3),
}
```

### Late Data Not Detected
```bash
# Check monitoring query
SELECT * FROM sql/05_monitoring/01_check_late_arrivals.sql;

# Verify loaded_at timestamp
SELECT MAX(loaded_at) FROM src_billing_transactions;
```

---

## Monitoring Queries

### Daily Health Check
```sql
-- Run at 06:00 AM UTC
SELECT 
    CURRENT_DATE as report_date,
    COUNT(*) as total_customers,
    SUM(total_revenue) as total_revenue,
    AVG(arpu) as avg_arpu,
    COUNT(CASE WHEN total_sessions > 0 THEN 1 END) as active_customers,
    MAX(updated_at) as last_update
FROM analytics.dw_user_analytics;
```

### Check Data Freshness
```sql
SELECT 
    EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - MAX(updated_at))) / 3600 as hours_since_update,
    COUNT(*) as customer_count
FROM analytics.dw_user_analytics;
```

### Check Quality Issues
```sql
SELECT 
    source_table,
    violation_type,
    COUNT(*) as count
FROM quarantine_table
WHERE detected_at > NOW() - INTERVAL '1 day'
GROUP BY source_table, violation_type;
```

### Check CRM Sync Lag
```sql
SELECT COUNT(DISTINCT b.customer_id) as unknown_customers
FROM src_billing_transactions b
LEFT JOIN src_customers c ON b.customer_id = c.customer_id
WHERE c.customer_id IS NULL
  AND CAST(b.transaction_date AS DATE) = CAST(CURRENT_DATE AS DATE);
```

---

## Security Checklist

- [ ] .env file NOT committed to git
- [ ] Service account key NOT committed to git
- [ ] PostgreSQL password NOT hardcoded
- [ ] BigQuery credentials in secure location
- [ ] Airflow connections use secure storage
- [ ] Database backups configured
- [ ] Access logs enabled
- [ ] Audit trail maintained

---

## Escalation Path

**Issue Type** → **First Check** → **Escalate To**

| Issue | Check | Escalate |
|-------|-------|----------|
| DAG not running | Airflow logs | DevOps |
| Data quality issue | Quarantine table | Data Engineering |
| Late data | Monitoring query | Source System Team |
| BigQuery error | GCP permissions | Cloud Admin |
| Database error | PostgreSQL logs | DBA |
| Performance issue | Query plan | Data Engineering |

---

## Documentation Map

| Document | Purpose | Audience |
|----------|---------|----------|
| README.md | Project overview | Everyone |
| CAPSTONE_SUBMISSION.md | Design decisions & Q&A | Reviewers |
| SETUP_AND_DEPLOYMENT.md | How to deploy | DevOps/Engineers |
| REVIEW_AND_OPTIMIZATION.md | What was improved | Architects |
| IMPLEMENTATION_SUMMARY.md | Changes made | Team leads |
| QUICK_REFERENCE.md | Common tasks | Daily users |

---

## Key Metrics to Monitor

### Daily
- [ ] DAG completion time
- [ ] Number of records processed
- [ ] Quality check results
- [ ] Data freshness (hours since update)

### Weekly
- [ ] Late-arriving data percentage
- [ ] Quarantine table size
- [ ] CRM sync lag
- [ ] Query performance

### Monthly
- [ ] Revenue trends
- [ ] Customer growth
- [ ] ARPU trends
- [ ] Churn indicators

---

## Alert Thresholds

| Alert | Threshold | Action |
|-------|-----------|--------|
| Late data | >1% of daily volume | Investigate source system |
| Data freshness | >24 hours stale | Check DAG logs |
| Quality issues | >1% of volume | Quarantine and investigate |
| CRM sync lag | >0.1% of revenue | Check CRM sync SLA |
| Task timeout | >2 hours | Increase timeout or optimize |

---

## Tips & Tricks

### Speed Up DAG Development
```bash
# Test single task
airflow tasks test datatel_telecom_pipeline_v2 stage_1_quality_checks 2025-05-24

# Dry run without executing
airflow dags test datatel_telecom_pipeline_v2 2025-05-24
```

### Debug SQL Issues
```bash
# Run SQL directly
psql -U datatel_user -d datatel_prod -h localhost -f sql/02_staging/01_create_stg_billing.sql

# Check execution plan
EXPLAIN ANALYZE SELECT * FROM staging.stg_billing LIMIT 1;
```

### Monitor Pipeline Health
```bash
# Watch DAG runs
watch -n 5 'airflow dags list-runs --dag-id datatel_telecom_pipeline_v2'

# Check task status
airflow tasks list-runs datatel_telecom_pipeline_v2
```

### Backfill Historical Data
```bash
# Reprocess specific date range
airflow dags backfill datatel_telecom_pipeline_v2 \
  --start-date 2025-05-01 \
  --end-date 2025-05-24
```

---

## Pre-Deployment Checklist

- [ ] All SQL files in correct directories
- [ ] DAG syntax validated
- [ ] PostgreSQL database created
- [ ] BigQuery dataset created
- [ ] Airflow connections configured
- [ ] Airflow variables set
- [ ] Test data loaded
- [ ] First DAG run successful
- [ ] Monitoring queries working
- [ ] Alerts configured
- [ ] Documentation reviewed
- [ ] Team trained

---

## 🎓 Learning Resources

- [Airflow Documentation](https://airflow.apache.org/docs/)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)
- [BigQuery Documentation](https://cloud.google.com/bigquery/docs)
- [SQL Best Practices](https://use-the-index-luke.com/)
- [Data Pipeline Patterns](https://www.oreilly.com/library/view/fundamentals-of-data/9781491974957/)

---