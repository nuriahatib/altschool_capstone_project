# Airflow Setup Guide - Datatel Telecom Pipeline

## Overview
This guide explains how to set up and run Apache Airflow with the Datatel Telecom Pipeline DAG on your local Windows machine.

## Prerequisites
- Python 3.10+ (we're using Python 3.14.3)
- Virtual environment activated (airflow_env)
- Apache Airflow 2.11.2 installed
- PostgreSQL provider installed

## Installation Status
✅ Apache Airflow 2.11.2 installed
✅ PostgreSQL provider installed
✅ All dependencies resolved

## Quick Start

### Step 1: Initialize Airflow (First Time Only)

Run the setup script:
```powershell
.\airflow_setup.ps1
```

This will:
- Create the AIRFLOW_HOME directory
- Initialize the Airflow database
- Create a default admin user (username: admin, password: admin)

### Step 2: Start the Airflow Webserver

Open a terminal and run:
```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
airflow webserver --port 8080
```

The webserver will start on http://localhost:8080

### Step 3: Start the Airflow Scheduler (New Terminal)

Open another terminal and run:
```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
airflow scheduler
```

The scheduler will start monitoring and executing DAGs.

### Step 4: Access the Airflow UI

1. Open your browser and go to: http://localhost:8080
2. Login with:
   - Username: `admin`
   - Password: `admin`

## DAG Configuration

### DAG Location
The DAG file is located at: `dags/datatel_telecom_pipeline_v2.py`

### DAG Details
- **DAG ID**: `datatel_telecom_pipeline_v2`
- **Schedule**: Daily at 02:00 AM UTC
- **Owner**: data-engineering
- **Retries**: 2 (with 5-minute delay)
- **Execution Timeout**: 2 hours

### DAG Stages
1. **Stage 1**: Data Quality Checks (4 parallel checks)
2. **Stage 2**: Staging Layer (3 parallel loads)
3. **Stage 3**: Transformation Layer (5 parallel aggregations)
4. **Stage 4**: Data Warehouse (2 sequential tasks)
5. **Stage 5**: Monitoring & Alerting (4 parallel checks)

## Database Connection Setup

### PostgreSQL Connection
To connect to your PostgreSQL database, you need to configure a connection in Airflow:

1. Go to Admin → Connections in the Airflow UI
2. Click "Create" to add a new connection
3. Fill in the details:
   - **Connection ID**: `postgres_source`
   - **Connection Type**: `Postgres`
   - **Host**: Your PostgreSQL host (e.g., localhost)
   - **Database**: Your database name
   - **Login**: Your PostgreSQL username
   - **Password**: Your PostgreSQL password
   - **Port**: 5432 (default)
4. Click "Save"

### BigQuery Connection (Optional)
If using Google Cloud BigQuery:

1. Go to Admin → Connections
2. Click "Create"
3. Fill in the details:
   - **Connection ID**: `google_cloud_bigquery`
   - **Connection Type**: `Google Cloud`
   - **Project ID**: Your GCP project ID
   - **Keyfile JSON**: Your service account JSON key
4. Click "Save"

## Running the DAG

### Manual Trigger
1. In the Airflow UI, find the DAG: `datatel_telecom_pipeline_v2`
2. Click the play button (▶) to trigger a manual run
3. Monitor the execution in the Graph View

### Scheduled Execution
The DAG will automatically run daily at 02:00 AM UTC based on the schedule interval.

## Monitoring

### View DAG Runs
- **Tree View**: Shows task execution history
- **Graph View**: Shows task dependencies
- **Gantt View**: Shows task timing and duration
- **Calendar View**: Shows DAG run history

### View Logs
Click on any task to view its execution logs and debug information.

## Troubleshooting

### Issue: "Airflow currently can be run on POSIX-compliant Operating Systems"
This is a warning on Windows. Airflow works fine on Windows for development/testing.

### Issue: Database connection fails
1. Verify PostgreSQL is running
2. Check connection credentials in Admin → Connections
3. Test the connection by clicking "Test" in the connection form

### Issue: DAG not appearing
1. Ensure the DAG file is in the `dags/` folder
2. Check that the DAG ID is unique
3. Restart the scheduler: `airflow scheduler`

### Issue: Tasks failing
1. Check the task logs in the Airflow UI
2. Verify database connections are configured
3. Ensure SQL files exist in the `sql/` directory

## Environment Variables

Set these before running Airflow:

```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
$env:AIRFLOW__CORE__DAGS_FOLDER = "$PWD\dags"
$env:AIRFLOW__CORE__LOAD_EXAMPLES = "False"
```

## SQL Files Structure

The DAG expects SQL files in the following structure:
```
sql/
├── 00_source/          # Source data tables
├── 01_data_quality/    # Data quality checks
├── 02_staging/         # Staging layer tables
├── 03_transformation/  # Transformation aggregations
├── 04_warehouse/       # Data warehouse tables
└── 05_monitoring/      # Monitoring queries
```

## Next Steps

1. **Configure Database Connection**: Set up your PostgreSQL connection in Airflow
2. **Verify SQL Files**: Ensure all SQL files are in place
3. **Test DAG**: Trigger a manual run to test the pipeline
4. **Monitor Execution**: Watch the DAG run and check logs
5. **Optimize**: Adjust parallelism and retry settings as needed

## Additional Resources

- [Apache Airflow Documentation](https://airflow.apache.org/docs/)
- [Airflow on Windows](https://airflow.apache.org/docs/apache-airflow/stable/start/index.html)
- [PostgreSQL Provider](https://airflow.apache.org/docs/apache-airflow-providers-postgres/stable/)

## Support

For issues or questions:
1. Check the Airflow logs: `airflow_home/logs/`
2. Review the DAG code: `dags/datatel_telecom_pipeline_v2.py`
3. Check the SQL files for syntax errors
4. Verify database connectivity

---

**Last Updated**: May 24, 2026
**Airflow Version**: 2.11.2
**Python Version**: 3.14.3
