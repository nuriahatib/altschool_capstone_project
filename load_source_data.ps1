# ============================================================================
# LOAD SOURCE DATA FROM CSV FILES INTO POSTGRESQL
# ============================================================================
# This script loads CSV data into the source tables
#
# Usage:
#   .\load_source_data.ps1
# ============================================================================

$PSQL_PATH = "C:\Program Files\PostgreSQL\15\bin\psql.exe"
$PSQL_COPY = "C:\Program Files\PostgreSQL\15\bin\psql.exe"

$DBHost = "localhost"
$DBPort = 5432
$Database = "datatel_pipeline"
$User = "postgres"

Write-Host "Loading Source Data into PostgreSQL"
Write-Host "====================================="
Write-Host ""

# ============================================================================
# STEP 1: CREATE TABLES
# ============================================================================

Write-Host "Step 1: Creating source tables..."
Write-Host ""

# Create billing transactions table
Write-Host "[RUN] Creating src_billing_transactions table..."
& $PSQL_PATH -h $DBHost -p $DBPort -U $User -d $Database -f "sql_processed/00_source/01_src_billing_transactions.sql" 2>&1 | Out-Null
if ($LASTEXITCODE -eq 0) {
    Write-Host "[OK] src_billing_transactions table created"
} else {
    Write-Host "[FAIL] Failed to create src_billing_transactions table"
}

# Create network sessions table
Write-Host "[RUN] Creating src_network_sessions table..."
& $PSQL_PATH -h $DBHost -p $DBPort -U $User -d $Database -f "sql_processed/00_source/02_src_network_sessions.sql" 2>&1 | Out-Null
if ($LASTEXITCODE -eq 0) {
    Write-Host "[OK] src_network_sessions table created"
} else {
    Write-Host "[FAIL] Failed to create src_network_sessions table"
}

# Create customers table
Write-Host "[RUN] Creating src_customers table..."
& $PSQL_PATH -h $DBHost -p $DBPort -U $User -d $Database -f "sql_processed/00_source/03_src_customers.sql" 2>&1 | Out-Null
if ($LASTEXITCODE -eq 0) {
    Write-Host "[OK] src_customers table created"
} else {
    Write-Host "[FAIL] Failed to create src_customers table"
}

Write-Host ""

# ============================================================================
# STEP 2: LOAD DATA FROM CSV FILES
# ============================================================================

Write-Host "Step 2: Loading data from CSV files..."
Write-Host ""

# Load billing transactions
Write-Host "[RUN] Loading billing transactions from CSV..."
$billingCsv = (Get-Item "sql/00_source/src_billing_transactions.csv").FullName
$loadBillingSQL = @"
COPY src_billing_transactions (transaction_id, customer_id, amount, currency, transaction_date)
FROM '$billingCsv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL 'NULL');
"@

$loadBillingSQL | & $PSQL_PATH -h $DBHost -p $DBPort -U $User -d $Database 2>&1 | Out-Null
if ($LASTEXITCODE -eq 0) {
    Write-Host "[OK] Billing transactions loaded"
} else {
    Write-Host "[FAIL] Failed to load billing transactions"
}

# Load network sessions
Write-Host "[RUN] Loading network sessions from CSV..."
$sessionsCsv = (Get-Item "sql/00_source/src_network_sessions.csv").FullName
$loadSessionsSQL = @"
COPY src_network_sessions (session_id, customer_id, session_start, session_end, duration_minutes, data_used_mb)
FROM '$sessionsCsv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL 'NULL');
"@

$loadSessionsSQL | & $PSQL_PATH -h $DBHost -p $DBPort -U $User -d $Database 2>&1 | Out-Null
if ($LASTEXITCODE -eq 0) {
    Write-Host "[OK] Network sessions loaded"
} else {
    Write-Host "[FAIL] Failed to load network sessions"
}

# Load customers
Write-Host "[RUN] Loading customers from CSV..."
$customersCsv = (Get-Item "sql/00_source/src_customers.csv").FullName
$loadCustomersSQL = @"
COPY src_customers (customer_id, name, email, phone, signup_date, plan_type)
FROM '$customersCsv'
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL 'NULL');
"@

$loadCustomersSQL | & $PSQL_PATH -h $DBHost -p $DBPort -U $User -d $Database 2>&1 | Out-Null
if ($LASTEXITCODE -eq 0) {
    Write-Host "[OK] Customers loaded"
} else {
    Write-Host "[FAIL] Failed to load customers"
}

Write-Host ""

# ============================================================================
# STEP 3: VERIFY DATA
# ============================================================================

Write-Host "Step 3: Verifying data..."
Write-Host ""

# Count billing transactions
Write-Host "[CHECK] Billing transactions:"
$countBillingSQL = "SELECT COUNT(*) as row_count FROM src_billing_transactions;"
$countBillingSQL | & $PSQL_PATH -h $DBHost -p $DBPort -U $User -d $Database 2>&1

# Count network sessions
Write-Host "[CHECK] Network sessions:"
$countSessionsSQL = "SELECT COUNT(*) as row_count FROM src_network_sessions;"
$countSessionsSQL | & $PSQL_PATH -h $DBHost -p $DBPort -U $User -d $Database 2>&1

# Count customers
Write-Host "[CHECK] Customers:"
$countCustomersSQL = "SELECT COUNT(*) as row_count FROM src_customers;"
$countCustomersSQL | & $PSQL_PATH -h $DBHost -p $DBPort -U $User -d $Database 2>&1

Write-Host ""
Write-Host "====================================="
Write-Host "Data loading complete!"
Write-Host "====================================="
