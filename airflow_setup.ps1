# Airflow Setup Script for Windows
# This script initializes Airflow and starts the webserver

Write-Host "========================================" -ForegroundColor Green
Write-Host "Datatel Telecom Pipeline - Airflow Setup" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

# Set Airflow home directory
$env:AIRFLOW_HOME = "$PSScriptRoot\airflow_home"
Write-Host "Setting AIRFLOW_HOME to: $env:AIRFLOW_HOME" -ForegroundColor Cyan

# Create airflow_home directory if it doesn't exist
if (-not (Test-Path $env:AIRFLOW_HOME)) {
    New-Item -ItemType Directory -Path $env:AIRFLOW_HOME | Out-Null
    Write-Host "Created AIRFLOW_HOME directory" -ForegroundColor Green
}

# Initialize Airflow database
Write-Host ""
Write-Host "Initializing Airflow database..." -ForegroundColor Cyan
airflow db init

# Create default admin user
Write-Host ""
Write-Host "Creating default admin user..." -ForegroundColor Cyan
airflow users create `
    --username admin `
    --password admin `
    --firstname Admin `
    --lastname User `
    --role Admin `
    --email admin@datatel.ng

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "Airflow Setup Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. Start the Airflow webserver: airflow webserver --port 8080" -ForegroundColor White
Write-Host "2. In another terminal, start the scheduler: airflow scheduler" -ForegroundColor White
Write-Host "3. Access the UI at: http://localhost:8080" -ForegroundColor White
Write-Host "4. Login with username: admin, password: admin" -ForegroundColor White
Write-Host ""
