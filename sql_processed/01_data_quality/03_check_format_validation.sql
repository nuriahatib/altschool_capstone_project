-- ============================================================================
-- STAGE 1: DATA QUALITY CHECKS - QUERY 3
-- ============================================================================
-- Query 3: Validate Date/Timestamp Formats Before Casting
--
-- PURPOSE:
-- Identifies records where date/timestamp columns cannot be safely cast to
-- proper TIMESTAMP types. Invalid formats will cause pipeline crashes during
-- the staging layer type conversion.
--
-- RISK IF UNADDRESSED:
-- - Pipeline crashes on CAST(transaction_date AS TIMESTAMP) in stg_billing
-- - Pipeline crashes on CAST(start_time AS TIMESTAMP) in stg_sessions
-- - Pipeline crashes on CAST(created_at AS TIMESTAMP) in stg_customers
-- - Entire DAG run fails; no data loads for the day
-- - Downstream aggregations become stale
--
-- STRATEGY:
-- Validate format before casting. Quarantine records with invalid formats.
-- Staging layer will only process records that pass this check.
--
-- ACTION:
-- If any invalid formats detected, quarantine and alert operations team.
-- ============================================================================

SELECT 
    'billing_transactions'::TEXT as source_table,
    COUNT(*) as invalid_format_count,
    COUNT(CASE 
        WHEN transaction_date !~ '^\d{4}-\d{2}-\d{2}' 
        AND transaction_date !~ '^\d{1,2}/\d{1,2}/\d{4}' 
        THEN 1 
    END) as invalid_date_format,
    '2026-05-24'::DATE as check_date
FROM src_billing_transactions
WHERE transaction_date IS NOT NULL
  AND (
    transaction_date !~ '^\d{4}-\d{2}-\d{2}'
    AND transaction_date !~ '^\d{1,2}/\d{1,2}/\d{4}'
    AND transaction_date !~ '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}'
  )

UNION ALL

SELECT 
    'network_sessions'::TEXT as source_table,
    COUNT(*) as invalid_format_count,
    COUNT(CASE 
        WHEN (start_time !~ '^\d{4}-\d{2}-\d{2}' OR end_time !~ '^\d{4}-\d{2}-\d{2}')
        THEN 1 
    END) as invalid_date_format,
    '2026-05-24'::DATE as check_date
FROM src_network_sessions
WHERE (start_time IS NOT NULL OR end_time IS NOT NULL)
  AND (
    (start_time IS NOT NULL AND start_time !~ '^\d{4}-\d{2}-\d{2}')
    OR (end_time IS NOT NULL AND end_time !~ '^\d{4}-\d{2}-\d{2}')
  )

UNION ALL

SELECT 
    'customers'::TEXT as source_table,
    COUNT(*) as invalid_format_count,
    COUNT(CASE 
        WHEN created_at !~ '^\d{4}-\d{2}-\d{2}' 
        THEN 1 
    END) as invalid_date_format,
    '2026-05-24'::DATE as check_date
FROM src_customers
WHERE created_at IS NOT NULL
  AND created_at !~ '^\d{4}-\d{2}-\d{2}';

