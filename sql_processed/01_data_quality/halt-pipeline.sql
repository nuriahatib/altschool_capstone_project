-- This query acts as a gatekeeper. 
-- In Airflow's SqlCheckOperator, if this returns anything other than True or a positive number, the task fails.
SELECT CASE 
    WHEN COUNT(*) = 0 THEN TRUE 
    ELSE FALSE 
END AS passed_quality_check
FROM quarantine_table
WHERE detected_at >= CURRENT_DATE;

