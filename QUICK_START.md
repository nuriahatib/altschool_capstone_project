# Quick Start - Datatel Telecom Pipeline

## Prerequisites
- Python 3.11 (already installed)
- Virtual environment created: `airflow_env_py311/`
- Airflow 2.11.2 installed and configured

## Start Airflow (2 terminals required)

### Terminal 1: Start Webserver
```powershell
.\START_AIRFLOW.ps1
```

**Expected Output:**
```
========================================
Starting Datatel Airflow Pipeline
========================================

AIRFLOW_HOME: F:\...\airflow_home

Starting Airflow Webserver on port 8080...
Access UI at: http://localhost:8080
Username: admin
Password: admin

Press Ctrl+C to stop the webserver
```

### Terminal 2: Start Scheduler
```powershell
.\START_SCHEDULER.ps1
```

**Expected Output:**
```
========================================
Starting Airflow Scheduler
========================================

AIRFLOW_HOME: F:\...\airflow_home

Starting Airflow Scheduler...
The scheduler will monitor and execute DAGs

Press Ctrl+C to stop the scheduler
```

## Access the UI

1. Open browser: **http://localhost:8080**
2. Login with:
   - Username: `admin`
   - Password: `admin`

## Trigger the DAG

1. In the Airflow UI, find `datatel_telecom_pipeline_v2`
2. Click the DAG name to open it
3. Click the **Play** button (▶) to trigger a run
4. Monitor execution in the UI

## Pipeline Stages

The DAG runs 5 stages:

1. **Data Quality Checks** (4 tasks)
   - Check null identifiers
   - Check duplicate identifiers
   - Check format validation
   - Check business logic

2. **Staging Layer** (3 tasks)
   - Create staging tables for billing, sessions, customers

3. **Transformation Layer** (5 tasks)
   - Aggregate user revenue
   - Aggregate user usage
   - Aggregate monthly revenue
   - Calculate ARPU
   - Calculate session distribution

4. **Data Warehouse** (2 tasks)
   - Create DW user analytics table
   - Merge DW user analytics

5. **Monitoring & Alerting** (4 tasks)
   - Check late arrivals
   - Check data freshness
   - Check data quality summary
   - Check CRM sync lag

## Stop Airflow

Press **Ctrl+C** in each terminal to stop the webserver and scheduler.

## Troubleshooting

### Port 8080 already in use
```powershell
# Find process using port 8080
netstat -ano | findstr :8080

# Kill the process (replace PID with actual process ID)
taskkill /PID <PID> /F
```

### DAG not showing
```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
.\airflow_env_py311\Scripts\airflow.exe dags list
```

### Reset database
```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
.\airflow_env_py311\Scripts\airflow.exe db reset
.\airflow_env_py311\Scripts\airflow.exe db init
.\airflow_env_py311\Scripts\airflow.exe users create --username admin --password admin --firstname Admin --lastname User --role Admin --email admin@datatel.ng
```

---

**Ready to go!** 🚀
