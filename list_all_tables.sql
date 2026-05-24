-- List all tables with row counts organized by pipeline stage

SELECT 'Stage 00: SOURCE' as stage, 'src_billing_transactions' as table_name, COUNT(*) as rows FROM src_billing_transactions
UNION ALL SELECT 'Stage 00: SOURCE', 'src_network_sessions', COUNT(*) FROM src_network_sessions
UNION ALL SELECT 'Stage 00: SOURCE', 'src_customers', COUNT(*) FROM src_customers
UNION ALL SELECT 'Stage 01: QUALITY', 'quarantine_table', COUNT(*) FROM quarantine_table
ORDER BY stage, table_name;
