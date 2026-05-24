-- ============================================================================
-- MONITORING: DATA QUALITY SUMMARY
-- ============================================================================
-- Purpose: Daily summary of data quality issues detected.
--
-- Metrics:
-- - Total records quarantined
-- - By violation type (null_id, duplicate_id, format_error, logic_error)
-- - By source table (billing, sessions, customers)
-- - Trend (increasing violations = source system degradation)
--
-- Action: Alert if violations exceed thresholds
-- ============================================================================

SELECT 
    CAST(detected_at AS DATE) as detection_date,
    source_table,
    violation_type,
    COUNT(*) as violation_count,
    COUNT(CASE WHEN investigation_status = 'PENDING' THEN 1 END) as pending_investigations,
    COUNT(CASE WHEN investigation_status = 'RESOLVED' THEN 1 END) as resolved_investigations,
    ROUND(
        100.0 * COUNT(*) / (SELECT COUNT(*) FROM quarantine_table WHERE CAST(detected_at AS DATE) = CAST(CURRENT_DATE AS DATE)),
        2
    ) as pct_of_daily_quarantines
FROM quarantine_table
WHERE CAST(detected_at AS DATE) = CAST(CURRENT_DATE AS DATE)
GROUP BY CAST(detected_at AS DATE), source_table, violation_type
ORDER BY violation_count DESC;

-- Alert thresholds:
-- - If total quarantines > 1% of daily volume, send alert
-- - If any violation type > 0.5% of daily volume, send alert
-- - If pending investigations > 100, send alert

