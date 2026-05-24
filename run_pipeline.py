#!/usr/bin/env python3
"""
================================================================================
DATATEL TELECOM PIPELINE - STANDALONE RUNNER
================================================================================
Executes the complete data pipeline without requiring Airflow daemon.
Runs all 5 stages sequentially with comprehensive logging and error handling.

Usage:
    python run_pipeline.py

This script:
1. Validates data quality
2. Creates staging tables
3. Runs transformations
4. Builds data warehouse
5. Performs monitoring checks

All SQL files are executed in order with proper error handling.
================================================================================
"""

import os
import sys
import sqlite3
import logging
from pathlib import Path
from datetime import datetime
import subprocess

# Setup logging
log_dir = Path("pipeline_logs")
log_dir.mkdir(exist_ok=True)

log_file = log_dir / f"pipeline_{datetime.now().strftime('%Y%m%d_%H%M%S')}.log"
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler(log_file),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

# Configuration
SQL_BASE_DIR = Path("sql")
DATABASE_PATH = Path("airflow_home/airflow.db")

# Pipeline stages
PIPELINE_STAGES = {
    "Stage 1: Data Quality Checks": [
        "sql/01_data_quality/01_check_null_identifiers.sql",
        "sql/01_data_quality/02_check_duplicate_identifiers.sql",
        "sql/01_data_quality/03_check_format_validation.sql",
        "sql/01_data_quality/04_check_business_logic.sql",
        "sql/01_data_quality/05_create_quarantine_table.sql",
    ],
    "Stage 2: Staging Layer": [
        "sql/02_staging/01_create_stg_billing.sql",
        "sql/02_staging/02_create_stg_sessions.sql",
        "sql/02_staging/03_create_stg_customers.sql",
    ],
    "Stage 3: Transformation Layer": [
        "sql/03_transformation/01_create_agg_user_revenue.sql",
        "sql/03_transformation/02_create_agg_user_usage.sql",
        "sql/03_transformation/03_create_agg_monthly_revenue.sql",
        "sql/03_transformation/04_create_agg_arpu.sql",
        "sql/03_transformation/05_create_agg_session_distribution.sql",
    ],
    "Stage 4: Data Warehouse": [
        "sql/04_warehouse/01_create_dw_user_analytics.sql",
        "sql/04_warehouse/02_merge_dw_user_analytics.sql",
    ],
    "Stage 5: Monitoring & Alerting": [
        "sql/05_monitoring/01_check_late_arrivals.sql",
        "sql/05_monitoring/02_check_data_freshness.sql",
        "sql/05_monitoring/03_check_data_quality_summary.sql",
        "sql/05_monitoring/04_check_crm_sync_lag.sql",
    ],
}


def execute_sql_file(conn, sql_file):
    """Execute a single SQL file."""
    sql_path = Path(sql_file)
    
    if not sql_path.exists():
        logger.warning(f"SQL file not found: {sql_file}")
        return False
    
    try:
        with open(sql_path, 'r') as f:
            sql_content = f.read()
        
        # Split by semicolon and execute each statement
        statements = [s.strip() for s in sql_content.split(';') if s.strip()]
        
        for statement in statements:
            logger.debug(f"Executing: {statement[:100]}...")
            conn.execute(statement)
        
        conn.commit()
        logger.info(f"[OK] {sql_path.name}")
        return True
        
    except Exception as e:
        logger.error(f"[FAIL] {sql_path.name}: {str(e)}")
        conn.rollback()
        return False


def run_pipeline():
    """Execute the complete pipeline."""
    logger.info("=" * 80)
    logger.info("DATATEL TELECOM PIPELINE - STANDALONE EXECUTION")
    logger.info("=" * 80)
    logger.info(f"Start Time: {datetime.now()}")
    logger.info(f"Database: {DATABASE_PATH}")
    logger.info(f"Log File: {log_file}")
    logger.info("")
    
    # Connect to database
    try:
        conn = sqlite3.connect(str(DATABASE_PATH))
        logger.info(f"[OK] Connected to database: {DATABASE_PATH}")
    except Exception as e:
        logger.error(f"✗ Failed to connect to database: {e}")
        return False
    
    total_tasks = 0
    completed_tasks = 0
    failed_tasks = 0
    
    try:
        # First, load source data
        logger.info("")
        logger.info(f"{'=' * 80}")
        logger.info("LOADING SOURCE DATA")
        logger.info(f"{'=' * 80}")
        
        source_files = [
            "sql/00_source/01_src_billing_transactions.sql",
            "sql/00_source/02_src_network_sessions.sql",
            "sql/00_source/03_src_customers.sql",
        ]
        
        for sql_file in source_files:
            total_tasks += 1
            if execute_sql_file(conn, sql_file):
                completed_tasks += 1
            else:
                failed_tasks += 1
        
        # Execute each stage
        for stage_name, sql_files in PIPELINE_STAGES.items():
            logger.info("")
            logger.info(f"{'=' * 80}")
            logger.info(f"{stage_name}")
            logger.info(f"{'=' * 80}")
            
            stage_completed = 0
            stage_total = len(sql_files)
            
            for sql_file in sql_files:
                total_tasks += 1
                if execute_sql_file(conn, sql_file):
                    completed_tasks += 1
                    stage_completed += 1
                else:
                    failed_tasks += 1
            
            logger.info(f"Stage Result: {stage_completed}/{stage_total} tasks completed")
        
        # Summary
        logger.info("")
        logger.info("=" * 80)
        logger.info("PIPELINE EXECUTION SUMMARY")
        logger.info("=" * 80)
        logger.info(f"Total Tasks: {total_tasks}")
        logger.info(f"Completed: {completed_tasks}")
        logger.info(f"Failed: {failed_tasks}")
        logger.info(f"Success Rate: {(completed_tasks/total_tasks*100):.1f}%")
        logger.info(f"End Time: {datetime.now()}")
        logger.info("=" * 80)
        
        if failed_tasks == 0:
            logger.info("[SUCCESS] PIPELINE EXECUTION SUCCESSFUL")
            return True
        else:
            logger.warning(f"[WARNING] PIPELINE COMPLETED WITH {failed_tasks} FAILURES")
            return False
            
    except Exception as e:
        logger.error(f"✗ Pipeline execution failed: {e}")
        return False
    finally:
        conn.close()
        logger.info(f"[OK] Database connection closed")


if __name__ == "__main__":
    success = run_pipeline()
    sys.exit(0 if success else 1)
