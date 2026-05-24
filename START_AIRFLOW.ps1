# Quick Start Script for Airflow
# Run this to start the webserver

Write-Host "========================================" -ForegroundColor Green
Write-Host "Starting Datatel Airflow Pipeline" -ForegroundColor Green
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

Write-Host "Starting Airflow Webserver on port 8080..." -ForegroundColor Yellow
Write-Host "Access UI at: http://localhost:8080" -ForegroundColor Cyan
Write-Host "Username: admin" -ForegroundColor Cyan
Write-Host "Password: admin" -ForegroundColor Cyan
Write-Host ""
Write-Host "Press Ctrl+C to stop the webserver" -ForegroundColor Yellow
Write-Host ""

# Start webserver using the airflow executable (Python 3.11 environment)
& "$PSScriptRoot\airflow_env_py311\Scripts\airflow.exe" webserver --port 8080
