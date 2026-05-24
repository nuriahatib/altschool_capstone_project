# ============================================================================
# DATATEL TELECOM PIPELINE - POSTGRESQL RUNNER
# ============================================================================
# Executes the complete data pipeline using PostgreSQL
# 
# Prerequisites:
# - PostgreSQL 15 installed at C:\Program Files\PostgreSQL\15
# - psql command available
# - Database connection configured
#
# Usage:
#   .\run_pipeline_postgres.ps1
# ============================================================================

param(
    [string]$DBHost = "localhost",
    [int]$DBPort = 5432,
    [string]$Database = "datatel_pipeline",
    [string]$User = "postgres",
    [string]$Password = "postgres"
)

# PostgreSQL paths
$PSQL_PATH = "C:\Program Files\PostgreSQL\15\bin\psql.exe"
$PSQL_DUMP = "C:\Program Files\PostgreSQL\15\bin\pg_dump.exe"

# SQL directories
$SQL_BASE = "sql_processed"
$LOG_DIR = "pipeline_logs"
$OUTPUT_DIR = "pipeline_output"

# Create directories
New-Item -ItemType Directory -Path $LOG_DIR -Force | Out-Null
New-Item -ItemType Directory -Path $OUTPUT_DIR -Force | Out-Null

# Log file
$TIMESTAMP = Get-Date -Format "yyyyMMdd_HHmmss"
$LOG_FILE = "$LOG_DIR\pipeline_$TIMESTAMP.log"

# ============================================================================
# FUNCTIONS
# ============================================================================

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "$timestamp - $Level - $Message"
    Write-Host $logMessage
    Add-Content -Path $LOG_FILE -Value $logMessage
}

function Execute-SQL {
    param(
        [string]$SqlFile,
        [string]$Description
    )
    
    if (-not (Test-Path $SqlFile)) {
        Write-Log "[SKIP] $Description - File not found: $SqlFile" "WARN"
        return $false
    }
    
    try {
        Write-Log "[RUN] $Description" "INFO"
        
        # Execute SQL file
        & $PSQL_PATH `
            -h $DBHost `
            -p $DBPort `
            -U $User `
            -d $Database `
            -f $SqlFile `
            -v ON_ERROR_STOP=1 `
            2>&1 | Out-Null
        
        if ($LASTEXITCODE -eq 0) {
            Write-Log "[OK] $Description" "INFO"
            return $true
        } else {
            Write-Log "[FAIL] $Description - Exit code: $LASTEXITCODE" "ERROR"
            return $false
        }
    }
    catch {
        Write-Log "[FAIL] $Description - Error: $_" "ERROR"
        return $false
    }
}

function Test-Connection {
    Write-Log "Testing PostgreSQL connection..." "INFO"
    
    try {
        & $PSQL_PATH `
            -h $DBHost `
            -p $DBPort `
            -U $User `
            -d "postgres" `
            -c "SELECT version();" `
            2>&1 | Out-Null
        
        if ($LASTEXITCODE -eq 0) {
            Write-Log "[OK] PostgreSQL connection successful" "INFO"
            return $true
        } else {
            Write-Log "[FAIL] PostgreSQL connection failed" "ERROR"
            return $false
        }
    }
    catch {
        Write-Log "[FAIL] PostgreSQL connection error: $_" "ERROR"
        return $false
    }
}

function Create-Database {
    Write-Log "Creating database: $Database" "INFO"
    
    try {
        & $PSQL_PATH `
            -h $DBHost `
            -p $DBPort `
            -U $User `
            -d "postgres" `
            -c "CREATE DATABASE $Database;" `
            2>&1 | Out-Null
        
        if ($LASTEXITCODE -eq 0 -or $LASTEXITCODE -eq 1) {
            Write-Log "[OK] Database ready: $Database" "INFO"
            return $true
        } else {
            Write-Log "[FAIL] Database creation failed" "ERROR"
            return $false
        }
    }
    catch {
        Write-Log "[FAIL] Database creation error: $_" "ERROR"
        return $false
    }
}

function Run-Pipeline {
    Write-Log "========================================" "INFO"
    Write-Log "DATATEL TELECOM PIPELINE - POSTGRESQL" "INFO"
    Write-Log "========================================" "INFO"
    Write-Log "Start Time: $(Get-Date)" "INFO"
    Write-Log "Database: $Database" "INFO"
    Write-Log "Host: $DBHost" "INFO"
    Write-Log "Port: $DBPort" "INFO"
    Write-Log "Log File: $LOG_FILE" "INFO"
    Write-Log "" "INFO"
    
    $totalTasks = 0
    $completedTasks = 0
    $failedTasks = 0
    
    # Test connection
    if (-not (Test-Connection)) {
        Write-Log "[FAIL] Cannot connect to PostgreSQL" "ERROR"
        return $false
    }
    
    # Create database
    if (-not (Create-Database)) {
        Write-Log "[FAIL] Cannot create database" "ERROR"
        return $false
    }
    
    # ========================================================================
    # STAGE 0: SOURCE DATA
    # ========================================================================
    Write-Log "" "INFO"
    Write-Log "========================================" "INFO"
    Write-Log "STAGE 0: SOURCE DATA" "INFO"
    Write-Log "========================================" "INFO"
    
    $sourceFiles = @(
        @{File = "$SQL_BASE/00_source/01_src_billing_transactions.sql"; Desc = "Source: Billing Transactions"},
        @{File = "$SQL_BASE/00_source/02_src_network_sessions.sql"; Desc = "Source: Network Sessions"},
        @{File = "$SQL_BASE/00_source/03_src_customers.sql"; Desc = "Source: Customers"}
    )
    
    foreach ($item in $sourceFiles) {
        $totalTasks++
        if (Execute-SQL $item.File $item.Desc) {
            $completedTasks++
        } else {
            $failedTasks++
        }
    }
    
    # ========================================================================
    # STAGE 1: DATA QUALITY CHECKS
    # ========================================================================
    Write-Log "" "INFO"
    Write-Log "========================================" "INFO"
    Write-Log "STAGE 1: DATA QUALITY CHECKS" "INFO"
    Write-Log "========================================" "INFO"
    
    $stage1Files = @(
        @{File = "$SQL_BASE/01_data_quality/01_check_null_identifiers.sql"; Desc = "Check: Null Identifiers"},
        @{File = "$SQL_BASE/01_data_quality/02_check_duplicate_identifiers.sql"; Desc = "Check: Duplicate Identifiers"},
        @{File = "$SQL_BASE/01_data_quality/03_check_format_validation.sql"; Desc = "Check: Format Validation"},
        @{File = "$SQL_BASE/01_data_quality/04_check_business_logic.sql"; Desc = "Check: Business Logic"},
        @{File = "$SQL_BASE/01_data_quality/05_create_quarantine_table.sql"; Desc = "Create: Quarantine Table"}
    )
    
    foreach ($item in $stage1Files) {
        $totalTasks++
        if (Execute-SQL $item.File $item.Desc) {
            $completedTasks++
        } else {
            $failedTasks++
        }
    }
    
    # ========================================================================
    # STAGE 2: STAGING LAYER
    # ========================================================================
    Write-Log "" "INFO"
    Write-Log "========================================" "INFO"
    Write-Log "STAGE 2: STAGING LAYER" "INFO"
    Write-Log "========================================" "INFO"
    
    $stage2Files = @(
        @{File = "$SQL_BASE/02_staging/01_create_stg_billing.sql"; Desc = "Staging: Billing"},
        @{File = "$SQL_BASE/02_staging/02_create_stg_sessions.sql"; Desc = "Staging: Sessions"},
        @{File = "$SQL_BASE/02_staging/03_create_stg_customers.sql"; Desc = "Staging: Customers"}
    )
    
    foreach ($item in $stage2Files) {
        $totalTasks++
        if (Execute-SQL $item.File $item.Desc) {
            $completedTasks++
        } else {
            $failedTasks++
        }
    }
    
    # ========================================================================
    # STAGE 3: TRANSFORMATION LAYER
    # ========================================================================
    Write-Log "" "INFO"
    Write-Log "========================================" "INFO"
    Write-Log "STAGE 3: TRANSFORMATION LAYER" "INFO"
    Write-Log "========================================" "INFO"
    
    $stage3Files = @(
        @{File = "$SQL_BASE/03_transformation/01_create_agg_user_revenue.sql"; Desc = "Transform: User Revenue"},
        @{File = "$SQL_BASE/03_transformation/02_create_agg_user_usage.sql"; Desc = "Transform: User Usage"},
        @{File = "$SQL_BASE/03_transformation/03_create_agg_monthly_revenue.sql"; Desc = "Transform: Monthly Revenue"},
        @{File = "$SQL_BASE/03_transformation/04_create_agg_arpu.sql"; Desc = "Transform: ARPU"},
        @{File = "$SQL_BASE/03_transformation/05_create_agg_session_distribution.sql"; Desc = "Transform: Session Distribution"}
    )
    
    foreach ($item in $stage3Files) {
        $totalTasks++
        if (Execute-SQL $item.File $item.Desc) {
            $completedTasks++
        } else {
            $failedTasks++
        }
    }
    
    # ========================================================================
    # STAGE 4: DATA WAREHOUSE
    # ========================================================================
    Write-Log "" "INFO"
    Write-Log "========================================" "INFO"
    Write-Log "STAGE 4: DATA WAREHOUSE" "INFO"
    Write-Log "========================================" "INFO"
    
    $stage4Files = @(
        @{File = "$SQL_BASE/04_warehouse/01_create_dw_user_analytics.sql"; Desc = "Warehouse: User Analytics"},
        @{File = "$SQL_BASE/04_warehouse/02_merge_dw_user_analytics.sql"; Desc = "Warehouse: Merge Analytics"}
    )
    
    foreach ($item in $stage4Files) {
        $totalTasks++
        if (Execute-SQL $item.File $item.Desc) {
            $completedTasks++
        } else {
            $failedTasks++
        }
    }
    
    # ========================================================================
    # STAGE 5: MONITORING & ALERTING
    # ========================================================================
    Write-Log "" "INFO"
    Write-Log "========================================" "INFO"
    Write-Log "STAGE 5: MONITORING & ALERTING" "INFO"
    Write-Log "========================================" "INFO"
    
    $stage5Files = @(
        @{File = "$SQL_BASE/05_monitoring/01_check_late_arrivals.sql"; Desc = "Monitor: Late Arrivals"},
        @{File = "$SQL_BASE/05_monitoring/02_check_data_freshness.sql"; Desc = "Monitor: Data Freshness"},
        @{File = "$SQL_BASE/05_monitoring/03_check_data_quality_summary.sql"; Desc = "Monitor: Quality Summary"},
        @{File = "$SQL_BASE/05_monitoring/04_check_crm_sync_lag.sql"; Desc = "Monitor: CRM Sync Lag"}
    )
    
    foreach ($item in $stage5Files) {
        $totalTasks++
        if (Execute-SQL $item.File $item.Desc) {
            $completedTasks++
        } else {
            $failedTasks++
        }
    }
    
    # ========================================================================
    # SUMMARY
    # ========================================================================
    Write-Log "" "INFO"
    Write-Log "========================================" "INFO"
    Write-Log "PIPELINE EXECUTION SUMMARY" "INFO"
    Write-Log "========================================" "INFO"
    Write-Log "Total Tasks: $totalTasks" "INFO"
    Write-Log "Completed: $completedTasks" "INFO"
    Write-Log "Failed: $failedTasks" "INFO"
    
    if ($totalTasks -gt 0) {
        $successRate = [math]::Round(($completedTasks / $totalTasks) * 100, 1)
        Write-Log "Success Rate: $successRate%" "INFO"
    }
    
    Write-Log "End Time: $(Get-Date)" "INFO"
    Write-Log "========================================" "INFO"
    
    if ($failedTasks -eq 0) {
        Write-Log "[SUCCESS] PIPELINE EXECUTION SUCCESSFUL" "INFO"
        return $true
    } else {
        Write-Log "[WARNING] PIPELINE COMPLETED WITH $failedTasks FAILURES" "WARN"
        return $false
    }
}

# ============================================================================
# MAIN
# ============================================================================

$success = Run-Pipeline

if ($success) {
    Write-Host ""
    Write-Host "Pipeline execution completed successfully!" -ForegroundColor Green
    exit 0
} else {
    Write-Host ""
    Write-Host "Pipeline execution completed with errors. Check log file: $LOG_FILE" -ForegroundColor Yellow
    exit 1
}
