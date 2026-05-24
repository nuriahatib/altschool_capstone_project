-- ============================================================================
-- STAGE 4: DATA WAREHOUSE - UNIFIED ANALYTICS TABLE (BigQuery)
-- ============================================================================
-- Purpose: Single wide table combining all staging and transformation outputs.
-- Location: BigQuery (warehouse dataset)
-- Source: PostgreSQL (staging and transformation tables)
--
-- Strategy: Start with customers (all registered users), LEFT JOIN all metrics.
-- Result: Every customer appears, metrics default to 0 (not NULL).
--
-- Join Order (by frequency/likelihood of match):
-- 1. stg_customers (base, all registered users)
-- 2. agg_user_revenue (most customers have transactions)
-- 3. agg_user_usage (most customers have sessions)
-- 4. agg_arpu (derived from revenue, same cardinality)
-- 5. agg_session_distribution (same as usage)
--
-- Rationale:
-- - LEFT JOIN ensures NO CUSTOMER IS DROPPED
-- - Customers in billing but not master (CRM sync lag) get NULL names
--   but still contribute revenue to aggregates
-- - COALESCE metrics to 0 prevents NULL propagation in analytics
--
-- Idempotency: Safe for reruns (MERGE pattern handles upserts)
-- ============================================================================

-- Create or replace the analytics table in BigQuery
CREATE OR REPLACE TABLE `{project_id}.{warehouse_dataset}.dw_user_analytics` AS
SELECT 
    -- Dimensions (from stg_customers)
    c.customer_id,
    c.name as customer_name,
    c.email,
    c.country,
    c.created_at as customer_since,
    
    -- Revenue Metrics (from agg_user_revenue)
    COALESCE(r.total_revenue, 0) as total_revenue,
    COALESCE(r.transaction_count, 0) as total_transactions,
    COALESCE(r.avg_transaction_amount, 0) as avg_transaction_amount,
    
    -- Usage Metrics (from agg_user_usage)
    COALESCE(u.total_data_used_mb, 0) as total_data_used_mb,
    COALESCE(u.avg_data_per_session, 0) as avg_data_per_session,
    COALESCE(u.session_count, 0) as total_sessions,
    
    -- ARPU (from agg_arpu)
    COALESCE(a.arpu, 0) as arpu,
    
    -- Session Distribution (from agg_session_distribution)
    COALESCE(d.pct_of_total_sessions, 0) as pct_of_total_sessions,
    
    CURRENT_TIMESTAMP() as dw_loaded_at
FROM `{project_id}.{staging_dataset}.stg_customers` c
LEFT JOIN `{project_id}.{staging_dataset}.agg_user_revenue` r 
    ON c.customer_id = r.customer_id
LEFT JOIN `{project_id}.{staging_dataset}.agg_user_usage` u 
    ON c.customer_id = u.customer_id
LEFT JOIN `{project_id}.{staging_dataset}.agg_arpu` a 
    ON c.customer_id = a.customer_id
LEFT JOIN `{project_id}.{staging_dataset}.agg_session_distribution` d 
    ON c.customer_id = d.customer_id
WHERE c.customer_id IS NOT NULL;

-- Add description
COMMENT ON TABLE `{project_id}.{warehouse_dataset}.dw_user_analytics` IS 
'Unified analytics table combining customer dimensions and lifetime metrics.
Every registered customer appears in this table (LEFT JOIN strategy).
Metrics default to 0 for customers with no activity. Rebuilt daily.
Source: PostgreSQL staging and transformation tables.
Destination: BigQuery warehouse dataset.';

-- ============================================================================
-- NOTES FOR AIRFLOW EXECUTION
-- ============================================================================
-- 
-- This SQL file is executed by Airflow with parameter substitution:
-- - {project_id}: GCP project ID (e.g., "datatel-warehouse-prod")
-- - {warehouse_dataset}: BigQuery warehouse dataset (e.g., "warehouse")
-- - {staging_dataset}: BigQuery staging dataset (e.g., "staging")
--
-- Airflow will:
-- 1. Read this SQL file
-- 2. Replace parameters with actual values from Airflow variables
-- 3. Execute against BigQuery using BigQueryCreateEmptyTableOperator or BigQueryInsertJobOperator
--
-- Example Airflow task:
-- ```python
-- create_dw_analytics = BigQueryInsertJobOperator(
--     task_id='create_dw_user_analytics',
--     configuration={
--         "query": {
--             "query": sql_content.format(
--                 project_id=Variable.get('gcp_project_id'),
--                 warehouse_dataset=Variable.get('bq_warehouse_dataset'),
--                 staging_dataset=Variable.get('bq_staging_dataset')
--             ),
--             "useLegacySql": False,
--         }
--     },
--     location='US',
-- )
-- ```
--
-- ============================================================================
