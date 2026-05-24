-- ============================================================================
-- MONITORING: DETECT LATE-ARRIVING DATA
-- ============================================================================
-- Purpose: Identify data arriving >6 hours after expected time.
--
-- Scenario: Billing data for May 24 should arrive by 02:00 AM on May 25.
-- If data arrives at 08:00 AM, it's 6 hours late and missed the DAG run.
--
-- Action: Alert operations team if >1% of daily volume is late.
--
-- Usage: Run this query at 06:00 AM UTC (before business reviews metrics)
-- ============================================================================

SELECT 
    CAST(transaction_date AS DATE) as transaction_date,
    COUNT(*) as late_record_count,
    ROUND(
        100.0 * COUNT(*) / (
            SELECT COUNT(*) 
            FROM src_billing_transactions 
            WHERE CAST(transaction_date AS DATE) = CAST(CURRENT_DATE - INTERVAL '1 day' AS DATE)
        ),
        2
    ) as pct_of_daily_volume,
    MIN(loaded_at) as earliest_load_time,
    MAX(loaded_at) as latest_load_time,
    CURRENT_TIMESTAMP as check_time
FROM src_billing_transactions
WHERE CAST(transaction_date AS DATE) = CAST(CURRENT_DATE - INTERVAL '1 day' AS DATE)
  AND loaded_at > (CURRENT_TIMESTAMP - INTERVAL '6 hours')
GROUP BY CAST(transaction_date AS DATE)
HAVING COUNT(*) > 0;

-- Alert threshold: If result set is not empty, send alert
-- Recommended action: Trigger manual DAG rerun for previous day

