# ============================================================================
# SQL PREPROCESSOR - Replace Airflow Template Variables
# ============================================================================
# Replaces Airflow template variables with actual values
# 
# Variables replaced:
# - {{ ds }} -> Current date (YYYY-MM-DD)
# - {{ ds_nodash }} -> Current date (YYYYMMDD)
# - {{ execution_date }} -> Current timestamp
# - {{ prev_ds }} -> Previous day
#
# Usage:
#   .\preprocess_sql.ps1 -InputDir "sql" -OutputDir "sql_processed"
# ============================================================================

param(
    [string]$InputDir = "sql",
    [string]$OutputDir = "sql_processed"
)

# Create output directory
New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null

# Get current date and related values
$today = Get-Date
$ds = $today.ToString("yyyy-MM-dd")
$ds_nodash = $today.ToString("yyyyMMdd")
$execution_date = $today.ToString("yyyy-MM-dd HH:mm:ss")
$prev_ds = $today.AddDays(-1).ToString("yyyy-MM-dd")

Write-Host "SQL Preprocessor"
Write-Host "================"
Write-Host "Input Directory: $InputDir"
Write-Host "Output Directory: $OutputDir"
Write-Host ""
Write-Host "Template Variables:"
Write-Host "  ds = $ds"
Write-Host "  ds_nodash = $ds_nodash"
Write-Host "  execution_date = $execution_date"
Write-Host "  prev_ds = $prev_ds"
Write-Host ""

# Process all SQL files
$sqlFiles = Get-ChildItem -Path $InputDir -Filter "*.sql" -Recurse

$processedCount = 0
foreach ($file in $sqlFiles) {
    # Get relative path correctly
    $fullPath = $file.FullName
    $basePath = (Get-Item $InputDir).FullName
    $relativePath = $fullPath.Substring($basePath.Length).TrimStart('\')
    $outputPath = Join-Path $OutputDir $relativePath
    
    # Create output directory if needed
    $outputFileDir = Split-Path $outputPath
    New-Item -ItemType Directory -Path $outputFileDir -Force | Out-Null
    
    # Read file
    $content = Get-Content $file.FullName -Raw
    
    # Replace template variables
    $content = $content -replace '\{\{\s*ds\s*\}\}', $ds
    $content = $content -replace '\{\{\s*ds_nodash\s*\}\}', $ds_nodash
    $content = $content -replace '\{\{\s*execution_date\s*\}\}', $execution_date
    $content = $content -replace '\{\{\s*prev_ds\s*\}\}', $prev_ds
    
    # Write output file
    Set-Content -Path $outputPath -Value $content
    
    Write-Host "[OK] Processed: $relativePath"
    $processedCount++
}

Write-Host ""
Write-Host "Processed $processedCount SQL files"
Write-Host "Output saved to: $OutputDir"
