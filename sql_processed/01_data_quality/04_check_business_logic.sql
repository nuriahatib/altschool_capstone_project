-- ============================================================================
-- STAGE 1: DATA QUALITY CHECKS - QUERY 4
-- ============================================================================
-- Query 4: Validate Business Logic Constraints
--
-- PURPOSE:
-- Identifies records that violate business logic rules:
-- - Session end_time should be >= start_time (detect clock synchronization errors)
-- - Transaction amounts should not be negative (unless explicitly marked as reversal)
-- - Session duration should be positive (end_time > start_time)
-- - Data consumed should not be negative
--
-- RISK IF UNADDRESSED:
-- - Negative session durations in aggregates (impossible metrics)
-- - Negative revenue in aggregates (inflated churn risk)
-- - Impossible ARPU calculations (negative divided by positive)
-- - Churn detection flags wrong customers (negative revenue = high-value?)
-- - Revenue operations reports show phantom refunds
--
-- STRATEGY:
-- Detect violations and quarantine. Staging layer will set duration to 0
-- for inverted timestamps (safe default). Negative amounts are flagged for
-- investigation but allowed to proceed (may be legitimate reversals).
--
-- ACTION:
-- If >1% of records violate business logic, alert operations team.
-- ============================================================================

SELECT 
    'network_sessions'::TEXT as source_table,
    COUNT(*) as logic_violation_count,
    COUNT(CASE 
        WHEN CAST(end_time AS TIMESTAMP) < CAST(start_time AS TIMESTAMP)
        THEN 1 
    END) as inverted_timestamps,
    COUNT(CASE 
        WHEN CAST(end_time AS TIMESTAMP) = CAST(start_time AS TIMESTAMP)
        THEN 1 
    END) as zero_duration_sessions,
    COUNT(CASE 
        WHEN data_used_mb < 0
        THEN 1 
    END) as negative_data_used,
    ROUND(
        100.0 * COUNT(*) / (SELECT COUNT(*) FROM src_network_sessions),
        2
    ) as pct_of_total_records,
    '2026-05-24'::DATE as check_date
FROM src_network_sessions
WHERE (
    CAST(end_time AS TIMESTAMP) < CAST(start_time AS TIMESTAMP)
    OR data_used_mb < 0
)

UNION ALL

SELECT 
    'billing_transactions'::TEXT as source_table,
    COUNT(*) as logic_violation_count,
    0 as inverted_timestamps,
    0 as zero_duration_sessions,
    COUNT(CASE 
        WHEN amount < 0
        THEN 1 
    END) as negative_data_used,
    ROUND(
        100.0 * COUNT(*) / (SELECT COUNT(*) FROM src_billing_transactions),
        2
    ) as pct_of_total_records,
    '2026-05-24'::DATE as check_date
FROM src_billing_transactions
WHERE amount < 0;

