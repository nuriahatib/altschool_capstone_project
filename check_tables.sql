-- Check all tables and their row counts
SELECT 
    tablename,
    CASE 
        WHEN tablename LIKE 'src_%' THEN 'SOURCE'
        WHEN tablename LIKE 'stg_%' THEN 'STAGING'
        WHEN tablename LIKE 'agg_%' THEN 'AGGREGATION'
        WHEN tablename LIKE 'dw_%' THEN 'WAREHOUSE'
        ELSE 'OTHER'
    END as stage,
    (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = 'public' AND table_name = pg_tables.tablename) as columns
FROM pg_tables 
WHERE schemaname = 'public'
ORDER BY stage, tablename;

-- Show row counts for each table
SELECT 'src_billing_transactions' as table_name, COUNT(*) as rows FROM src_billing_transactions
UNION ALL SELECT 'src_network_sessions', COUNT(*) FROM src_network_sessions
UNION ALL SELECT 'src_customers', COUNT(*) FROM src_customers
UNION ALL SELECT 'quarantine_table', COUNT(*) FROM quarantine_table
ORDER BY table_name;
