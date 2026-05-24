# Start Airflow Scheduler
# Run this in a separate terminal while the webserver is running

Write-Host "========================================" -ForegroundColor Green
Write-Host "Starting Airflow Scheduler" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

# Set environment variable
$env:AIRFLOW_HOME = "$PSScriptRoot\airflow_home"

Write-Host "AIRFLOW_HOME: $env:AIRFLOW_HOME" -ForegroundColor Cyan
Write-Host ""

# Check if airflow_home exists
if (-not (Test-Path $env:AIRFLOW_HOME)) {
    Write-Host "ERROR: airflow_home directory not found!" -ForegroundColor Red
    Write-Host "Please run airflow_setup.ps1 first" -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "Starting Airflow Scheduler..." -ForegroundColor Yellow
Write-Host "The scheduler will monitor and execute DAGs" -ForegroundColor Cyan
Write-Host ""
Write-Host "Press Ctrl+C to stop the scheduler" -ForegroundColor Yellow
Write-Host ""

# Start scheduler using the airflow executable (Python 3.11 environment)
& "$PSScriptRoot\airflow_env_py311\Scripts\airflow.exe" scheduler
