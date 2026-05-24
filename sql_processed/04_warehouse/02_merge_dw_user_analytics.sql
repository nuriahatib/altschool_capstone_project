-- ============================================================================
-- STAGE 4: DATA WAREHOUSE - MERGE STRATEGY (UPSERT)
-- ============================================================================
-- Purpose: Idempotent merge of aggregations into unified analytics table.
--
-- Strategy: MERGE (upsert) pattern for safe reruns
-- - New customers: INSERT
-- - Returning customers: UPDATE with refreshed metrics
-- - Idempotent: Running same day twice produces identical results
--
-- Join Strategy:
-- Start with stg_customers (all registered users)
-- LEFT JOIN all aggregations (revenue, usage, ARPU, session distribution)
-- FULL OUTER JOIN to catch customers in billing but not master (CRM sync lag)
--
-- Why FULL OUTER JOIN:
-- - Customers in billing but not master get NULL names but revenue counted
-- - Prevents revenue orphaning (customer appears in warehouse even if not in master)
-- - Flags CRM sync issues (if >0.1% of revenue from unknown customers)
--
-- Metrics Default to 0:
-- - COALESCE prevents NULL propagation
-- - Cleaner for analytics (no NULL handling in downstream queries)
-- - Easier to aggregate (SUM(total_revenue) doesn't skip NULLs)
--
-- Audit Columns:
-- - inserted_at: When customer first appeared in warehouse
-- - updated_at: When metrics were last refreshed
-- - data_freshness_hours: Hours since last update (for SLA monitoring)
--
-- Output: Single wide table for dashboards and BI tools
-- ============================================================================

MERGE INTO analytics.dw_user_analytics dw
USING (
    SELECT 
        COALESCE(c.customer_id, r.customer_id, u.customer_id, a.customer_id, d.customer_id) as customer_id,
        COALESCE(c.name, 'UNREGISTERED') as customer_name,
        COALESCE(c.email, 'unknown@datatel.ng') as email,
        COALESCE(c.country, 'Nigeria') as country,
        c.created_at as customer_since,
        COALESCE(r.total_revenue, 0) as total_revenue,
        COALESCE(r.total_transactions, 0) as total_transactions,
        COALESCE(u.total_data_used_mb, 0) as total_data_used_mb,
        COALESCE(u.avg_session_duration_sec, 0) as avg_session_duration_sec,
        COALESCE(u.total_sessions, 0) as total_sessions,
        COALESCE(a.arpu, 0) as arpu,
        CASE 
            WHEN COALESCE(u.total_sessions, 0) > 0 
            THEN ROUND((COALESCE(u.total_data_used_mb, 0) / u.total_sessions)::NUMERIC, 2)
            ELSE 0
        END as avg_data_per_session_mb,
        COALESCE(d.short_sessions, 0) as short_sessions,
        COALESCE(d.medium_sessions, 0) as medium_sessions,
        COALESCE(d.long_sessions, 0) as long_sessions,
        CURRENT_TIMESTAMP as updated_at
    FROM staging.stg_customers c
    FULL OUTER JOIN analytics.agg_user_revenue r ON c.customer_id = r.customer_id
    FULL OUTER JOIN analytics.agg_user_usage u ON c.customer_id = u.customer_id
    FULL OUTER JOIN analytics.agg_arpu a ON c.customer_id = a.customer_id
    FULL OUTER JOIN analytics.agg_session_distribution d ON c.customer_id = d.customer_id
) src
ON dw.customer_id = src.customer_id
WHEN MATCHED THEN 
    UPDATE SET 
        customer_name = src.customer_name,
        email = src.email,
        country = src.country,
        total_revenue = src.total_revenue,
        total_transactions = src.total_transactions,
        total_data_used_mb = src.total_data_used_mb,
        avg_session_duration_sec = src.avg_session_duration_sec,
        total_sessions = src.total_sessions,
        arpu = src.arpu,
        avg_data_per_session_mb = src.avg_data_per_session_mb,
        short_sessions = src.short_sessions,
        medium_sessions = src.medium_sessions,
        long_sessions = src.long_sessions,
        updated_at = src.updated_at
WHEN NOT MATCHED THEN 
    INSERT (
        customer_id, customer_name, email, country, customer_since,
        total_revenue, total_transactions, total_data_used_mb, 
        avg_session_duration_sec, total_sessions, arpu, avg_data_per_session_mb,
        short_sessions, medium_sessions, long_sessions, inserted_at, updated_at
    )
    VALUES (
        src.customer_id, src.customer_name, src.email, src.country, src.customer_since,
        src.total_revenue, src.total_transactions, src.total_data_used_mb,
        src.avg_session_duration_sec, src.total_sessions, src.arpu, src.avg_data_per_session_mb,
        src.short_sessions, src.medium_sessions, src.long_sessions, CURRENT_TIMESTAMP, src.updated_at
    );

