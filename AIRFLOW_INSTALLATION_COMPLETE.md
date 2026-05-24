# ✅ Airflow Installation & Setup Complete!

## Status: Ready to Use

Your Airflow environment has been successfully set up and configured for the Datatel Telecom Pipeline project.

---

## What Was Done

### 1. ✅ Airflow Installed
- **Version**: 2.11.2 (latest compatible with Python 3.14)
- **Database**: SQLite (airflow_home/airflow.db)
- **Executor**: SequentialExecutor (for development/testing)

### 2. ✅ Database Initialized
- Airflow metadata database created
- All required tables initialized
- Ready for DAG execution

### 3. ✅ Admin User Created
- **Username**: admin
- **Password**: admin
- **Role**: Admin (full access)

### 4. ✅ DAG Updated
- **File**: `dags/datatel_telecom_pipeline_v2.py`
- **Status**: Ready to load
- **Features**:
  - Fallback support for PostgreSQL provider
  - 5-stage pipeline (Quality → Staging → Transform → Warehouse → Monitor)
  - Graceful degradation if PostgreSQL provider unavailable

### 5. ✅ Configuration Files Created
- `airflow_home/airflow.cfg` - Main configuration
- `START_AIRFLOW.ps1` - Quick start script
- `START_SCHEDULER.ps1` - Scheduler start script
- `AIRFLOW_SETUP.md` - Detailed setup guide
- `AIRFLOW_READY.md` - Quick reference guide

---

## Quick Start

### Step 1: Start Airflow Webserver

```powershell
.\START_AIRFLOW.ps1
```

Or manually:
```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
airflow webserver --port 8080
```

### Step 2: Access the UI

Open your browser and go to: **http://localhost:8080**

**Login Credentials:**
- Username: `admin`
- Password: `admin`

### Step 3: Start the Scheduler (Optional)

In a new terminal:
```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
airflow scheduler
```

---

## DAG Information

### DAG ID
`datatel_telecom_pipeline_v2`

### Pipeline Stages
1. **Stage 1**: Data Quality Checks (4 parallel tasks)
2. **Stage 2**: Staging Layer (3 parallel loads)
3. **Stage 3**: Transformation Layer (5 parallel aggregations)
4. **Stage 4**: Data Warehouse (2 sequential tasks)
5. **Stage 5**: Monitoring & Alerting (4 parallel checks)

### Schedule
- **Frequency**: Daily
- **Time**: 02:00 AM UTC
- **Catchup**: Disabled

### Execution
- **Owner**: data-engineering
- **Retries**: 2 (with 5-minute delay)
- **Timeout**: 2 hours
- **Max Active Runs**: 1

---

## Database Connection Setup

### For PostgreSQL Execution

To run the DAG with actual database operations:

1. **Open Airflow UI**: http://localhost:8080
2. **Navigate to**: Admin → Connections
3. **Create Connection**:
   - **Connection ID**: `postgres_source`
   - **Connection Type**: `Postgres`
   - **Host**: Your PostgreSQL host
   - **Database**: Your database name
   - **Login**: Your username
   - **Password**: Your password
   - **Port**: 5432

4. **Test Connection**: Click "Test" to verify

### Without PostgreSQL

The DAG will run with BashOperator placeholders if PostgreSQL provider is unavailable. This is useful for:
- Testing the DAG structure
- Verifying task dependencies
- Dry-run execution

---

## File Structure

```
project_root/
├── dags/
│   └── datatel_telecom_pipeline_v2.py    # Main DAG (updated)
├── sql/
│   ├── 00_source/                        # Source tables
│   ├── 01_data_quality/                  # Quality checks
│   ├── 02_staging/                       # Staging layer
│   ├── 03_transformation/                # Transformations
│   ├── 04_warehouse/                     # Data warehouse
│   └── 05_monitoring/                    # Monitoring queries
├── airflow_home/
│   ├── airflow.cfg                       # Configuration
│   ├── airflow.db                        # SQLite database
│   ├── logs/                             # Task logs
│   └── plugins/                          # Custom plugins
├── START_AIRFLOW.ps1                     # Quick start
├── START_SCHEDULER.ps1                   # Scheduler start
├── airflow_setup.ps1                     # Setup script
├── AIRFLOW_SETUP.md                      # Setup guide
├── AIRFLOW_READY.md                      # Quick reference
└── AIRFLOW_INSTALLATION_COMPLETE.md      # This file
```

---

## Useful Commands

### List all DAGs
```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
airflow dags list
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

### List connections
```powershell
airflow connections list
```

### Create connection from CLI
```powershell
airflow connections add postgres_source \
  --conn-type postgres \
  --conn-host localhost \
  --conn-login user \
  --conn-password password \
  --conn-port 5432 \
  --conn-schema database_name
```

---

## Troubleshooting

### Issue: "airflow command not found"
**Solution**: Activate the virtual environment first
```powershell
& ".\airflow_env\Scripts\Activate.ps1"
```

### Issue: "DAG not appearing in UI"
**Solution**:
1. Verify DAG file is in `dags/` folder
2. Check DAG syntax: `airflow dags list`
3. Restart scheduler

### Issue: "Cannot connect to database"
**Solution**:
1. Verify PostgreSQL is running
2. Check connection credentials in Admin → Connections
3. Test connection by clicking "Test" button

### Issue: "Task failed - SQL file not found"
**Solution**:
1. Verify SQL files exist in `sql/` directory
2. Check file paths in DAG definition
3. Verify relative paths are correct

---

## Next Steps

1. **✅ Airflow Installed** - Done!
2. **⏭️ Start Webserver** - Run `.\START_AIRFLOW.ps1`
3. **⏭️ Configure PostgreSQL** - Set up connection in Admin → Connections
4. **⏭️ Test DAG** - Trigger manually from UI
5. **⏭️ Monitor Execution** - Watch logs and task status
6. **⏭️ Schedule Production** - DAG will run automatically at 02:00 AM UTC

---

## System Information

- **Python Version**: 3.14.3
- **Airflow Version**: 2.11.2
- **Database**: SQLite
- **Operating System**: Windows
- **Shell**: PowerShell/Bash

---

## Support & Documentation

- **Airflow Docs**: https://airflow.apache.org/docs/
- **PostgreSQL Provider**: https://airflow.apache.org/docs/apache-airflow-providers-postgres/
- **DAG File**: `dags/datatel_telecom_pipeline_v2.py`
- **Setup Guide**: `AIRFLOW_SETUP.md`
- **Quick Reference**: `AIRFLOW_READY.md`

---

## Summary

Your Airflow environment is fully configured and ready to run the Datatel Telecom Pipeline! 

**To get started immediately:**
1. Run `.\START_AIRFLOW.ps1`
2. Open http://localhost:8080
3. Login with admin/admin
4. Configure PostgreSQL connection (optional)
5. Trigger the DAG manually to test

**For production scheduling:**
1. Run the scheduler in a separate terminal
2. DAG will automatically execute daily at 02:00 AM UTC

---

**Last Updated**: May 24, 2026
**Status**: ✅ Ready for Use
**Airflow Version**: 2.11.2
**Python Version**: 3.14.3
