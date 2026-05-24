# ✅ Airflow is Running!

## Status: ACTIVE

Your Airflow webserver is now running and ready to use!

---

## Access Information

### Web UI
- **URL**: http://localhost:8080
- **Username**: admin
- **Password**: admin

### Webserver Status
- **Port**: 8080
- **Status**: ✅ Running
- **Process**: Airflow Webserver

---

## What You Can Do Now

### 1. View the DAG
1. Open http://localhost:8080 in your browser
2. Login with admin/admin
3. Look for `datatel_telecom_pipeline_v2` in the DAG list
4. Click on it to view the pipeline structure

### 2. Trigger the DAG Manually
1. In the DAG view, click the play button (▶)
2. Select "Trigger DAG"
3. Monitor the execution in the Graph View

### 3. View Task Logs
1. Click on any task in the Graph View
2. Select "Log" tab to see execution details
3. Check for any errors or warnings

### 4. Configure Database Connection
1. Go to Admin → Connections
2. Click "Create"
3. Add your PostgreSQL connection details:
   - **Connection ID**: postgres_source
   - **Connection Type**: Postgres
   - **Host**: Your PostgreSQL host
   - **Database**: Your database name
   - **Login**: Your username
   - **Password**: Your password
   - **Port**: 5432

---

## Next Steps

### Option 1: Test the DAG (Recommended)
1. Trigger the DAG manually from the UI
2. Watch the tasks execute
3. Check the logs for any issues
4. Verify all tasks complete successfully

### Option 2: Start the Scheduler
To enable automatic DAG execution at scheduled times:

**In a new terminal:**
```powershell
.\START_SCHEDULER.ps1
```

The scheduler will:
- Monitor the DAG for scheduled execution
- Run the DAG daily at 02:00 AM UTC
- Handle retries and error notifications

### Option 3: Configure PostgreSQL
To run the DAG with actual database operations:

1. Ensure PostgreSQL is running
2. Create a database for the pipeline
3. Configure the connection in Airflow (Admin → Connections)
4. Update the DAG parameters if needed

---

## Useful URLs

- **Airflow UI**: http://localhost:8080
- **DAG List**: http://localhost:8080/dags
- **Admin Panel**: http://localhost:8080/admin
- **Connections**: http://localhost:8080/admin/connection
- **Variables**: http://localhost:8080/admin/variable

---

## Troubleshooting

### Issue: "Cannot connect to database"
- Verify PostgreSQL is running
- Check connection credentials in Admin → Connections
- Test the connection by clicking "Test"

### Issue: "DAG not appearing"
- Refresh the page (F5)
- Check that the DAG file is in `dags/` folder
- Verify DAG syntax is correct

### Issue: "Task failed"
- Click on the task to view logs
- Check the error message in the logs
- Verify SQL files exist in the `sql/` directory

### Issue: "Webserver not responding"
- Check if the process is still running
- Restart the webserver: `.\START_AIRFLOW.ps1`
- Check for port conflicts (port 8080)

---

## File Structure

```
project_root/
├── dags/
│   └── datatel_telecom_pipeline_v2.py    # Main DAG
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
│   ├── logs/                             # Task execution logs
│   └── plugins/                          # Custom plugins
├── START_AIRFLOW.ps1                     # Start webserver
├── START_SCHEDULER.ps1                   # Start scheduler
└── AIRFLOW_RUNNING.md                    # This file
```

---

## System Information

- **Airflow Version**: 3.2.1
- **Python Version**: 3.14.3
- **Database**: SQLite (airflow_home/airflow.db)
- **Executor**: SequentialExecutor
- **Operating System**: Windows

---

## Quick Commands

### View DAG details
```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
& ".\airflow_env\Scripts\python.exe" -m airflow dags info datatel_telecom_pipeline_v2
```

### List all DAGs
```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
& ".\airflow_env\Scripts\python.exe" -m airflow dags list
```

### Trigger DAG from CLI
```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
& ".\airflow_env\Scripts\python.exe" -m airflow dags trigger datatel_telecom_pipeline_v2
```

### View task logs
```powershell
$env:AIRFLOW_HOME = "$PWD\airflow_home"
& ".\airflow_env\Scripts\python.exe" -m airflow tasks logs datatel_telecom_pipeline_v2 task_id 2026-05-24
```

---

## Support

For more information, see:
- `AIRFLOW_SETUP.md` - Detailed setup guide
- `AIRFLOW_READY.md` - Quick reference
- `AIRFLOW_INSTALLATION_COMPLETE.md` - Installation summary
- `dags/datatel_telecom_pipeline_v2.py` - DAG source code

---

## Summary

✅ **Airflow is running and ready to use!**

1. **Access the UI**: http://localhost:8080 (admin/admin)
2. **View the DAG**: Look for `datatel_telecom_pipeline_v2`
3. **Test it**: Trigger manually from the UI
4. **Monitor**: Watch the tasks execute in real-time
5. **Schedule**: Start the scheduler for automatic execution

**Enjoy your Datatel Telecom Pipeline! 🚀**

---

**Last Updated**: May 24, 2026
**Status**: ✅ Running
**Airflow Version**: 3.2.1
