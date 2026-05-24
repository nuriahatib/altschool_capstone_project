-- ============================================================================
-- MONITORING: CRM SYNC LAG DETECTION
-- ============================================================================
-- Purpose: Identify customers in billing but not in master (CRM sync lag).
--
-- Scenario: Customer registers in billing system, immediately billed, but
-- CRM master record hasn't synced yet. Results in NULL customer names in warehouse.
--
-- Metrics:
-- - Count of customers in billing but not master
-- - Revenue attributed to unknown customers
-- - Percentage of total revenue affected
--
-- Action: Alert if >0.1% of revenue is from unknown customers
-- ============================================================================

SELECT 
    COUNT(DISTINCT b.customer_id) as unknown_customer_count,
    COALESCE(SUM(b.amount), 0) as revenue_from_unknown_customers,
    ROUND(
        100.0 * COALESCE(SUM(b.amount), 0) / (SELECT COALESCE(SUM(amount), 0) FROM src_billing_transactions),
        4
    ) as pct_of_total_revenue,
    CURRENT_TIMESTAMP as check_time
FROM src_billing_transactions b
LEFT JOIN src_customers c ON b.customer_id = c.customer_id
WHERE c.customer_id IS NULL
  AND CAST(b.transaction_date AS DATE) = CAST(CURRENT_DATE AS DATE);

-- Alert threshold: If pct_of_total_revenue > 0.1%, send alert
-- Recommended action: Check CRM sync SLA (should complete within 1 hour)

