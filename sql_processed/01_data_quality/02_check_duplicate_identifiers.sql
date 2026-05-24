-- ============================================================================
-- STAGE 1: DATA QUALITY CHECKS - QUERY 2
-- ============================================================================
-- Query 2: Detect Duplicate Primary Identifiers
--
-- PURPOSE:
-- Identifies transaction_id and session_id values that appear more than once
-- in their respective source tables. These duplicates arrive from:
-- - Retry logic in source systems (transaction failed, was retried)
-- - Message queue redelivery (session logged twice)
-- - ETL failures (partial load rerun)
--
-- RISK IF UNADDRESSED:
-- - Revenue is DOUBLE-COUNTED: same ₦5,000 transaction appears twice
-- - Session metrics are DOUBLE-COUNTED: one 100MB session becomes 200MB
-- - ARPU is inflated: customers appear more valuable than reality
-- - Churn detection is corrupted: session counts are artificially high
-- - Causes regulatory/audit failures: reported revenue != actual revenue
--
-- STRATEGY:
-- The staging layer will deduplicate by keeping the MOST RECENT record
-- (by transaction_date or session timestamp). This assumes the retry
-- represents a correction or confirmation, not a different event.
--
-- ACTION:
-- Do not block pipeline if duplicates exist—they are expected and handled.
-- Alert if duplicate rate exceeds historical baseline (e.g., > 2% of volume).
-- ============================================================================

SELECT 
    'billing_transactions'::TEXT as source_table,
    transaction_id,
    COUNT(*) as occurrence_count,
    COUNT(DISTINCT customer_id) as distinct_customers,
    MIN(transaction_date) as first_occurrence,
    MAX(transaction_date) as last_occurrence,
    '2026-05-24'::DATE as check_date
FROM src_billing_transactions
WHERE transaction_id IS NOT NULL
GROUP BY transaction_id
HAVING COUNT(*) > 1
ORDER BY occurrence_count DESC

UNION ALL

SELECT 
    'network_sessions'::TEXT as source_table,
    session_id::TEXT,
    COUNT(*) as occurrence_count,
    COUNT(DISTINCT customer_id) as distinct_customers,
    MIN(start_time::TEXT) as first_occurrence,
    MAX(start_time::TEXT) as last_occurrence,
    '2026-05-24'::DATE as check_date
FROM src_network_sessions
WHERE session_id IS NOT NULL
GROUP BY session_id
HAVING COUNT(*) > 1
ORDER BY occurrence_count DESC;

