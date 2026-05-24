-- Verify all tables in the pipeline

SELECT 'Stage 00: SOURCE' as stage, 'src_billing_transactions' as table_name, COUNT(*) as rows FROM src_billing_transactions
UNION ALL SELECT 'Stage 00: SOURCE', 'src_network_sessions', COUNT(*) FROM src_network_sessions
UNION ALL SELECT 'Stage 00: SOURCE', 'src_customers', COUNT(*) FROM src_customers
UNION ALL SELECT 'Stage 01: QUALITY', 'quarantine_table', COUNT(*) FROM quarantine_table
UNION ALL SELECT 'Stage 02: STAGING', 'stg_billing', COUNT(*) FROM stg_billing
UNION ALL SELECT 'Stage 02: STAGING', 'stg_sessions', COUNT(*) FROM stg_sessions
UNION ALL SELECT 'Stage 02: STAGING', 'stg_customers', COUNT(*) FROM stg_customers
UNION ALL SELECT 'Stage 03: TRANSFORM', 'agg_user_revenue', COUNT(*) FROM agg_user_revenue
UNION ALL SELECT 'Stage 03: TRANSFORM', 'agg_user_usage', COUNT(*) FROM agg_user_usage
UNION ALL SELECT 'Stage 03: TRANSFORM', 'agg_monthly_revenue', COUNT(*) FROM agg_monthly_revenue
UNION ALL SELECT 'Stage 03: TRANSFORM', 'agg_arpu', COUNT(*) FROM agg_arpu
UNION ALL SELECT 'Stage 03: TRANSFORM', 'agg_session_distribution', COUNT(*) FROM agg_session_distribution
UNION ALL SELECT 'Stage 04: WAREHOUSE', 'dw_user_analytics', COUNT(*) FROM dw_user_analytics
UNION ALL SELECT 'Stage 04: WAREHOUSE', 'dw_user_analytics_merged', COUNT(*) FROM dw_user_analytics_merged
ORDER BY stage, table_name;
