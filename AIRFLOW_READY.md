# ✅ Airflow Setup Complete!

## Installation Summary

Apache Airflow has been successfully installed and configured for the Datatel Telecom Pipeline project.

### What Was Installed
- ✅ Apache Airflow 2.11.2
- ✅ PostgreSQL Provider (apache-airflow-providers-postgres 6.7.0)
- ✅ All required dependencies
- ✅ Airflow database initialized (SQLite)
- ✅ Admin user created (username: admin, password: admin)

### System Information
- **Python Version**: 3.14.3
- **Airflow Version**: 2.11.2
- **Database**: SQLite (airflow_home/airflow.db)
- **Executor**: SequentialExecutor (for development)
- **Operating System**: Windows

---

## Quick Start Guide

### Option 1: Start Webserver Only (Recommended for Testing)

```powershell
.\START_AIRFLOW.ps1
```

Then access the UI at: **http://localhost:8080**

### Option 2: Start Both Webserver and Scheduler

**Terminal 1 - Start Webserver:**
```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
airflow webserver --port 8080
```

**Terminal 2 - Start Scheduler (in a new terminal):**
```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
airflow scheduler
```

### Login Credentials
- **Username**: admin
- **Password**: admin

---

## DAG Information

### DAG File Location
`dags/datatel_telecom_pipeline_v2.py`

### DAG Details
| Property | Value |
|----------|-------|
| DAG ID | datatel_telecom_pipeline_v2 |
| Schedule | Daily at 02:00 AM UTC |
| Owner | data-engineering |
| Retries | 2 (with 5-minute delay) |
| Execution Timeout | 2 hours |
| Max Active Runs | 1 |

### DAG Pipeline Stages

```
Stage 1: Data Quality Checks (4 parallel tasks)
    ↓
Quality Gate Decision
    ↓
Stage 2: Staging Layer (3 parallel loads)
    ↓
Stage 3: Transformation Layer (5 parallel aggregations)
    ↓
Stage 4: Data Warehouse (2 sequential tasks)
    ↓
Stage 5: Monitoring & Alerting (4 parallel checks)
```

---

## Database Connection Setup

### PostgreSQL Connection (Required for DAG Execution)

1. **Open Airflow UI**: http://localhost:8080
2. **Navigate to**: Admin → Connections
3. **Click**: Create
4. **Fill in the form**:
   - **Connection ID**: `postgres_source`
   - **Connection Type**: `Postgres`
   - **Host**: Your PostgreSQL host (e.g., localhost)
   - **Database**: Your database name
   - **Login**: Your PostgreSQL username
   - **Password**: Your PostgreSQL password
   - **Port**: 5432
5. **Click**: Save

### Test the Connection
- Click the connection you just created
- Click "Test" to verify connectivity

---

## Running the DAG

### Manual Trigger (Testing)

1. In Airflow UI, find: `datatel_telecom_pipeline_v2`
2. Click the play button (▶) to trigger
3. Monitor execution in Graph View

### Automatic Execution

The DAG will automatically run daily at 02:00 AM UTC (based on schedule_interval).

### View Execution

- **Tree View**: Historical task execution
- **Graph View**: Task dependencies and status
- **Gantt View**: Task timing and duration
- **Calendar View**: DAG run history

---

## File Structure

```
project_root/
├── dags/
│   └── datatel_telecom_pipeline_v2.py    # Main DAG file
├── sql/
│   ├── 00_source/                        # Source tables
│   ├── 01_data_quality/                  # Quality checks
│   ├── 02_staging/                       # Staging layer
│   ├── 03_transformation/                # Transformations
│   ├── 04_warehouse/                     # Data warehouse
│   └── 05_monitoring/                    # Monitoring queries
├── airflow_home/
│   ├── airflow.cfg                       # Airflow configuration
│   ├── airflow.db                        # SQLite database
│   ├── logs/                             # Task execution logs
│   └── plugins/                          # Custom plugins
├── START_AIRFLOW.ps1                     # Quick start script
├── START_SCHEDULER.ps1                   # Scheduler start script
├── airflow_setup.ps1                     # Setup script
└── AIRFLOW_SETUP.md                      # Detailed setup guide
```

---

## Troubleshooting

### Issue: "Cannot connect to database"
**Solution**: 
- Verify PostgreSQL is running
- Check connection credentials in Admin → Connections
- Test connection by clicking "Test" button

### Issue: "DAG not appearing in UI"
**Solution**:
- Ensure DAG file is in `dags/` folder
- Check DAG syntax: `airflow dags list`
- Restart scheduler

### Issue: "Task failed - SQL file not found"
**Solution**:
- Verify SQL files exist in `sql/` directory
- Check file paths in DAG definition
- Verify relative paths are correct

### Issue: "Airflow on Windows warning"
**Note**: This is expected. Airflow works fine on Windows for development/testing.

---

## Useful Commands

### List all DAGs
```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
airflow dags list
```

### List all connections
```powershell
airflow connections list
```

### View DAG details
```powershell
airflow dags info datatel_telecom_pipeline_v2
```

### Trigger DAG manually
```powershell
airflow dags trigger datatel_telecom_pipeline_v2
```

### View task logs
```powershell
airflow tasks logs datatel_telecom_pipeline_v2 task_id 2026-05-24
```

### Reset DAG (delete all runs)
```powershell
airflow dags delete datatel_telecom_pipeline_v2
```

---

## Next Steps

1. **✅ Airflow Installed** - Done!
2. **⏭️ Configure PostgreSQL Connection** - Set up in Admin → Connections
3. **⏭️ Verify SQL Files** - Ensure all SQL files are in place
4. **⏭️ Test DAG** - Trigger a manual run
5. **⏭️ Monitor Execution** - Watch logs and task status
6. **⏭️ Schedule Production Run** - DAG will run automatically at 02:00 AM UTC

---

## Configuration Files

### airflow_home/airflow.cfg
Main Airflow configuration file with settings for:
- Database connection
- Executor type
- Logging
- Email notifications
- Security settings

### dags/datatel_telecom_pipeline_v2.py
Main DAG definition with:
- Task definitions
- Dependencies
- Error handling
- Monitoring

---

## Support & Documentation

- **Airflow Docs**: https://airflow.apache.org/docs/
- **PostgreSQL Provider**: https://airflow.apache.org/docs/apache-airflow-providers-postgres/
- **DAG File**: `dags/datatel_telecom_pipeline_v2.py`
- **Setup Guide**: `AIRFLOW_SETUP.md`

---

## Summary

Your Airflow environment is ready to run the Datatel Telecom Pipeline! 

**To get started:**
1. Run `.\START_AIRFLOW.ps1` to start the webserver
2. Open http://localhost:8080 in your browser
3. Login with admin/admin
4. Configure PostgreSQL connection in Admin → Connections
5. Trigger the DAG manually to test

**For production scheduling:**
1. Run the scheduler in a separate terminal: `.\START_SCHEDULER.ps1`
2. The DAG will automatically execute daily at 02:00 AM UTC

---

**Last Updated**: May 24, 2026
**Status**: ✅ Ready for Use
**Airflow Version**: 2.11.2
**Python Version**: 3.14.3
