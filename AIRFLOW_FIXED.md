# Airflow Setup - FIXED ✓

## Problem Resolved

The initial Airflow installation had a critical compatibility issue:
- **Python 3.14** is too new for Airflow 2.7.2
- Python 3.14 removed the `distutils` module
- Pendulum 2.x (required by Airflow 2.7.2) needs `distutils` to build
- This created an impossible situation

## Solution Implemented

Created a **new virtual environment using Python 3.11** with **Airflow 2.11.2**:

### Why Python 3.11?
- Airflow 2.11.2 is fully compatible with Python 3.11
- All dependencies (including Pendulum 2.x) work perfectly
- Python 3.11 is stable and widely supported
- This is the recommended approach for Windows

### Installation Steps Completed

1. ✓ Created new venv: `py -3.11 -m venv airflow_env_py311`
2. ✓ Installed Airflow 2.11.2 with all providers
3. ✓ Initialized database: `airflow db init`
4. ✓ Created admin user: `admin / admin`
5. ✓ Updated startup scripts to use new environment
6. ✓ Verified DAG loads: `datatel_telecom_pipeline_v2` ✓

## Current Status

| Component | Status | Details |
|-----------|--------|---------|
| Python Version | ✓ | 3.11.9 |
| Airflow Version | ✓ | 2.11.2 |
| Database | ✓ | SQLite at `airflow_home/airflow.db` |
| Admin User | ✓ | username: admin, password: admin |
| DAG Loaded | ✓ | `datatel_telecom_pipeline_v2` recognized |
| Webserver | ✓ | Ready to start on port 8080 |
| Scheduler | ✓ | Ready to start |

## How to Start Airflow

### Terminal 1 - Start Webserver
```powershell
.\START_AIRFLOW.ps1
```
Then access the UI at: **http://localhost:8080**

### Terminal 2 - Start Scheduler (in a separate terminal)
```powershell
.\START_SCHEDULER.ps1
```

## What Changed

### Old Environment (Failed)
- `airflow_env/` - Python 3.14 with Airflow 2.7.2
- Issue: Pendulum 3.2.0 incompatible with Airflow 2.7.2
- Issue: Python 3.14 removed `distutils` needed for Pendulum 2.x

### New Environment (Working)
- `airflow_env_py311/` - Python 3.11 with Airflow 2.11.2
- All dependencies compatible
- Ready for production use

## Next Steps

1. Start the webserver: `.\START_AIRFLOW.ps1`
2. Start the scheduler: `.\START_SCHEDULER.ps1`
3. Access UI at http://localhost:8080
4. Trigger the DAG from the UI
5. Monitor task execution in the scheduler terminal

## Troubleshooting

If you encounter issues:

1. **Webserver won't start**: Check that port 8080 is not in use
   ```powershell
   netstat -ano | findstr :8080
   ```

2. **DAG not showing**: Verify DAG file is in `dags/` folder
   ```powershell
   $env:AIRFLOW_HOME = "$PWD\airflow_home"
   .\airflow_env_py311\Scripts\airflow.exe dags list
   ```

3. **Database issues**: Reinitialize the database
   ```powershell
   $env:AIRFLOW_HOME = "$PWD\airflow_home"
   .\airflow_env_py311\Scripts\airflow.exe db reset
   .\airflow_env_py311\Scripts\airflow.exe db init
   ```

## Files Modified

- `START_AIRFLOW.ps1` - Updated to use `airflow_env_py311`
- `START_SCHEDULER.ps1` - Updated to use `airflow_env_py311`

## Files Created

- `airflow_env_py311/` - New Python 3.11 virtual environment with Airflow 2.11.2

---

**Status**: ✓ Ready to use
**Last Updated**: 2026-05-24
