-- ============================================================================
-- STAGE 1: DATA QUALITY CHECKS - QUERY 1
-- ============================================================================
-- Query 1: Detect NULL Primary Identifiers
--
-- PURPOSE:
-- Identifies records where customer_id, transaction_id, or session_id are NULL.
-- These are orphaned or incomplete records that cannot be linked to a customer
-- or uniquely identified.
--
-- RISK IF UNADDRESSED:
-- - Revenue orphaned to NULL customer cannot be attributed (lost revenue tracking)
-- - Transactions with no ID cannot be deduplicated (data corrupts over time)
-- - Sessions with no customer cannot be linked to usage profiles
-- - Aggregate metrics become incorrect (customer counts don't match reality)
-- - Cannot slice data by customer_id for churn/revenue analysis
--
-- STRATEGY:
-- NULL records are QUARANTINED (not dropped). Staging layer explicitly rejects them.
-- Operations team can investigate source system failures that caused the NULLs.
--
-- ACTION:
-- If NULL rate exceeds 0.1% of daily volume, trigger alert (suggests source system outage).
-- ============================================================================

SELECT 
    'billing_transactions'::TEXT as source_table,
    COUNT(*) as null_record_count,
    COUNT(CASE WHEN transaction_id IS NULL THEN 1 END) as null_transaction_id,
    COUNT(CASE WHEN customer_id IS NULL THEN 1 END) as null_customer_id,
    COUNT(CASE WHEN amount IS NULL THEN 1 END) as null_amount,
    ROUND(
        100.0 * COUNT(*) / (SELECT COUNT(*) FROM src_billing_transactions),
        2
    ) as pct_of_total_records,
    '2026-05-24'::DATE as check_date
FROM src_billing_transactions
WHERE transaction_id IS NULL 
   OR customer_id IS NULL
   OR amount IS NULL

UNION ALL

SELECT 
    'network_sessions'::TEXT as source_table,
    COUNT(*) as null_record_count,
    COUNT(CASE WHEN session_id IS NULL THEN 1 END) as null_session_id,
    COUNT(CASE WHEN customer_id IS NULL THEN 1 END) as null_customer_id,
    COUNT(CASE WHEN data_used_mb IS NULL THEN 1 END) as null_data_used,
    ROUND(
        100.0 * COUNT(*) / (SELECT COUNT(*) FROM src_network_sessions),
        2
    ) as pct_of_total_records,
    '2026-05-24'::DATE as check_date
FROM src_network_sessions
WHERE session_id IS NULL 
   OR customer_id IS NULL
   OR data_used_mb IS NULL

UNION ALL

SELECT 
    'customers'::TEXT as source_table,
    COUNT(*) as null_record_count,
    COUNT(CASE WHEN customer_id IS NULL THEN 1 END) as null_customer_id,
    COUNT(CASE WHEN name IS NULL THEN 1 END) as null_name,
    COUNT(CASE WHEN email IS NULL THEN 1 END) as null_email,
    ROUND(
        100.0 * COUNT(*) / (SELECT COUNT(*) FROM src_customers),
        2
    ) as pct_of_total_records,
    '2026-05-24'::DATE as check_date
FROM src_customers
WHERE customer_id IS NULL 
   OR name IS NULL 
   OR email IS NULL;

