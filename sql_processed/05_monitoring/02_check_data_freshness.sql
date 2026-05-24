-- ============================================================================
-- MONITORING: CHECK DATA FRESHNESS SLA
-- ============================================================================
-- Purpose: Verify that warehouse metrics are current (updated within SLA).
--
-- SLA: Warehouse should be updated by 03:00 AM UTC (1 hour after DAG start)
--
-- Metrics:
-- - Hours since last update
-- - Number of customers with stale data
-- - Percentage of customers affected
--
-- Action: Alert if >5% of customers have data older than 24 hours
-- ============================================================================

SELECT 
    EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - MAX(updated_at))) / 3600 as hours_since_update,
    COUNT(*) as customer_count,
    COUNT(CASE WHEN EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - updated_at)) / 3600 > 24 THEN 1 END) as stale_customer_count,
    ROUND(
        100.0 * COUNT(CASE WHEN EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - updated_at)) / 3600 > 24 THEN 1 END) / COUNT(*),
        2
    ) as pct_stale,
    CURRENT_TIMESTAMP as check_time
FROM analytics.dw_user_analytics;

-- Alert threshold: If pct_stale > 5%, send alert
-- Recommended action: Check DAG logs for failures

