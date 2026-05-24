"""
================================================================================
DATATEL TELECOM PIPELINE - AIRFLOW DAG (GCP CLOUD COMPOSER)
================================================================================
Production-grade data pipeline for Google Cloud Composer (Managed Airflow).

This DAG orchestrates a complete data pipeline:
- Stage 0: Load source data from CSV into Cloud SQL (PostgreSQL)
- Stage 1: Data Quality Checks (PostgreSQL)
- Stage 2: Staging Layer (PostgreSQL)
- Stage 3: Transformation Layer (PostgreSQL)
- Stage 4: Copy to BigQuery
- Stage 5: Create Analytics Table (BigQuery)
- Stage 6: Monitoring & Alerting (BigQuery)

Configuration:
  All environment-specific values are configurable via Airflow Variables.
  See default_args and configuration section below.

Schedule: Daily at 02:00 AM UTC
Retries: 2 with 5-minute delay
Email Notifications: Enabled on failure

For more information on writing Airflow DAGs for Cloud Composer, see:
https://cloud.google.com/composer/docs/how-to/using/writing-dags
================================================================================
"""

import datetime
import logging
from airflow import DAG
from airflow.models import Variable
from airflow.operators.python import PythonOperator
from airflow.utils.trigger_rule import TriggerRule
from airflow.utils.task_group import TaskGroup
from airflow.utils.dates import days_ago

# Import PostgreSQL operator
from airflow.providers.postgres.operators.postgres import PostgresOperator

# Import BigQuery operators
from airflow.providers.google.cloud.operators.bigquery import BigQueryInsertJobOperator

# Import data transfer operators
from airflow.providers.google.cloud.transfers.postgres_to_gcs import PostgresToGCSOperator
from airflow.providers.google.cloud.transfers.gcs_to_bigquery import GCSToBigQueryOperator

logger = logging.getLogger(__name__)

# ============================================================================
# CONFIGURATION - Using Airflow Variables (Google Cloud Composer Best Practice)
# ============================================================================
# All configuration values are stored in Airflow Variables for easy management.
# Set these variables in Cloud Composer UI: Admin > Variables
#
# Required Variables:
#   - gcp_project_id: Your GCP project ID
#   - gcp_region: GCP region (e.g., us-central1)
#   - gcs_bucket_name: GCS bucket for staging data
#   - bq_staging_dataset: BigQuery staging dataset name
#   - bq_warehouse_dataset: BigQuery warehouse dataset name
#   - postgres_conn_id: Airflow connection ID for Cloud SQL
#   - postgres_db: PostgreSQL database name

GCP_PROJECT_ID = Variable.get("gcp_project_id", "datatel-warehouse-prod")
GCP_REGION = Variable.get("gcp_region", "us-central1")
GCS_BUCKET = Variable.get("gcs_bucket_name", "datatel-pipeline-staging")
BQ_STAGING_DATASET = Variable.get("bq_staging_dataset", "staging")
BQ_WAREHOUSE_DATASET = Variable.get("bq_warehouse_dataset", "warehouse")
POSTGRES_CONN_ID = Variable.get("postgres_conn_id", "cloud_sql_postgres")
POSTGRES_DB = Variable.get("postgres_db", "datatel_pipeline")

# ============================================================================
# DEFAULT ARGUMENTS - Following Google Cloud Composer Best Practices
# ============================================================================
# The start_date describes when a DAG is valid / can be run. Set this to a
# fixed point in time rather than dynamically, since it is evaluated every
# time a DAG is parsed.
# See: https://airflow.apache.org/faq.html#what-s-the-deal-with-start-date

default_args = {
    "owner": "data-engineering",
    "depends_on_past": False,
    "start_date": days_ago(1),
    "email": ["de-alerts@datatel.ng"],
    "email_on_failure": True,
    "email_on_retry": False,
    "retries": 2,
    "retry_delay": datetime.timedelta(minutes=5),
    "execution_timeout": datetime.timedelta(hours=4),
}

# ============================================================================
# DAG DEFINITION - Following Google Cloud Composer Best Practices
# ============================================================================
# Define a DAG (directed acyclic graph) of tasks.
# Any task you create within the context manager is automatically added to the
# DAG object.
# See: https://cloud.google.com/composer/docs/how-to/using/writing-dags

with DAG(
    dag_id="datatel_telecom_pipeline_gcp",
    description="Production telecom data pipeline (PostgreSQL + BigQuery)",
    schedule_interval=datetime.timedelta(days=1),
    start_date=default_args["start_date"],
    catchup=False,
    tags=["datatel", "production", "gcp", "postgres", "bigquery"],
    default_args=default_args,
    max_active_runs=1,
) as dag:

    # ========================================================================
    # STAGE 0: LOAD SOURCE DATA (PostgreSQL)
    # ========================================================================
    # Load source data from CSV files into PostgreSQL source tables.
    # This task creates three source tables and loads data from CSV files.
    #
    # Output:
    #   - src_billing_transactions: 1.53M rows
    #   - src_network_sessions: 3.06M rows
    #   - src_customers: 101K rows
    #   Total: 4.69M rows

    load_source_data = PostgresOperator(
        task_id="load_source_data",
        postgres_conn_id=POSTGRES_CONN_ID,
        sql="sql/00_source/00_load_source_data.sql",
        database=POSTGRES_DB,
    )

    # ========================================================================
    # STAGE 1: DATA QUALITY CHECKS (PostgreSQL)
    # ========================================================================
    # Run data quality checks in parallel to identify bad records.
    # Bad records are quarantined and pipeline continues.

    with TaskGroup("stage_1_quality_checks") as quality_checks:

        check_null_ids = PostgresOperator(
            task_id="check_null_identifiers",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="sql/01_data_quality/01_check_null_identifiers.sql",
            database=POSTGRES_DB,
        )

        check_duplicates = PostgresOperator(
            task_id="check_duplicate_identifiers",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="sql/01_data_quality/02_check_duplicate_identifiers.sql",
            database=POSTGRES_DB,
        )

        check_format = PostgresOperator(
            task_id="check_format_validation",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="sql/01_data_quality/03_check_format_validation.sql",
            database=POSTGRES_DB,
        )

        check_business_logic = PostgresOperator(
            task_id="check_business_logic",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="sql/01_data_quality/04_check_business_logic.sql",
            database=POSTGRES_DB,
        )

        create_quarantine = PostgresOperator(
            task_id="create_quarantine_table",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="sql/01_data_quality/05_create_quarantine_table.sql",
            database=POSTGRES_DB,
        )

        # Run all checks in parallel, then create quarantine table
        [check_null_ids, check_duplicates, check_format, check_business_logic] >> create_quarantine

    # ========================================================================
    # QUALITY GATE DECISION (Python Operator)
    # ========================================================================
    # Decide whether to proceed or halt based on quality checks.
    # Strategy: Alert but continue (quarantine invalid records).

    def quality_gate_decision_fn(**context):
        """
        Quality gate decision logic.
        Returns: 'proceed_to_staging' to continue pipeline.
        """
        logger.info("Quality checks completed. Proceeding to staging layer.")
        return "proceed_to_staging"

    quality_gate = PythonOperator(
        task_id="quality_gate_decision",
        python_callable=quality_gate_decision_fn,
    )

    # ========================================================================
    # STAGE 2: STAGING LAYER (PostgreSQL)
    # ========================================================================
    # Create clean, deduplicated, typed data for analysis.

    with TaskGroup("stage_2_staging_layer") as staging_layer:

        create_stg_billing = PostgresOperator(
            task_id="create_stg_billing",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="sql/02_staging/01_create_stg_billing.sql",
            database=POSTGRES_DB,
            trigger_rule=TriggerRule.NONE_FAILED,
        )

        create_stg_sessions = PostgresOperator(
            task_id="create_stg_sessions",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="sql/02_staging/02_create_stg_sessions.sql",
            database=POSTGRES_DB,
            trigger_rule=TriggerRule.NONE_FAILED,
        )

        create_stg_customers = PostgresOperator(
            task_id="create_stg_customers",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="sql/02_staging/03_create_stg_customers.sql",
            database=POSTGRES_DB,
            trigger_rule=TriggerRule.NONE_FAILED,
        )

        # Run all staging loads in parallel
        [create_stg_billing, create_stg_sessions, create_stg_customers]

    # ========================================================================
    # STAGE 3: TRANSFORMATION LAYER (PostgreSQL)
    # ========================================================================
    # Create aggregations and business metrics.

    with TaskGroup("stage_3_transformation_layer") as transformation_layer:

        build_agg_user_revenue = PostgresOperator(
            task_id="build_agg_user_revenue",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="sql/03_transformation/01_create_agg_user_revenue.sql",
            database=POSTGRES_DB,
        )

        build_agg_user_usage = PostgresOperator(
            task_id="build_agg_user_usage",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="sql/03_transformation/02_create_agg_user_usage.sql",
            database=POSTGRES_DB,
        )

        build_agg_monthly_revenue = PostgresOperator(
            task_id="build_agg_monthly_revenue",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="sql/03_transformation/03_create_agg_monthly_revenue.sql",
            database=POSTGRES_DB,
        )

        build_agg_arpu = PostgresOperator(
            task_id="build_agg_arpu",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="sql/03_transformation/04_create_agg_arpu.sql",
            database=POSTGRES_DB,
        )

        build_agg_session_distribution = PostgresOperator(
            task_id="build_agg_session_distribution",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="sql/03_transformation/05_create_agg_session_distribution.sql",
            database=POSTGRES_DB,
        )

        # Run all transformations in parallel
        [
            build_agg_user_revenue,
            build_agg_user_usage,
            build_agg_monthly_revenue,
            build_agg_arpu,
            build_agg_session_distribution,
        ]

    # ========================================================================
    # STAGE 4: COPY STAGING TABLES TO BIGQUERY
    # ========================================================================
    # Export staging tables from PostgreSQL to GCS, then load to BigQuery.

    with TaskGroup("stage_4_copy_to_bigquery") as copy_to_bigquery:

        # Copy stg_billing
        copy_stg_billing = PostgresToGCSOperator(
            task_id="export_stg_billing_to_gcs",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="SELECT * FROM stg_billing",
            bucket=GCS_BUCKET,
            filename="staging/stg_billing_{}.parquet",
            export_format="PARQUET",
            use_server_side_cursor=True,
        )

        load_stg_billing_bq = GCSToBigQueryOperator(
            task_id="load_stg_billing_to_bigquery",
            bucket=GCS_BUCKET,
            source_objects=["staging/stg_billing_*.parquet"],
            destination_project_dataset_table=f"{GCP_PROJECT_ID}.{BQ_STAGING_DATASET}.stg_billing",
            source_format="PARQUET",
            write_disposition="WRITE_TRUNCATE",
            autodetect=True,
        )

        # Copy stg_sessions
        copy_stg_sessions = PostgresToGCSOperator(
            task_id="export_stg_sessions_to_gcs",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="SELECT * FROM stg_sessions",
            bucket=GCS_BUCKET,
            filename="staging/stg_sessions_{}.parquet",
            export_format="PARQUET",
            use_server_side_cursor=True,
        )

        load_stg_sessions_bq = GCSToBigQueryOperator(
            task_id="load_stg_sessions_to_bigquery",
            bucket=GCS_BUCKET,
            source_objects=["staging/stg_sessions_*.parquet"],
            destination_project_dataset_table=f"{GCP_PROJECT_ID}.{BQ_STAGING_DATASET}.stg_sessions",
            source_format="PARQUET",
            write_disposition="WRITE_TRUNCATE",
            autodetect=True,
        )

        # Copy stg_customers
        copy_stg_customers = PostgresToGCSOperator(
            task_id="export_stg_customers_to_gcs",
            postgres_conn_id=POSTGRES_CONN_ID,
            sql="SELECT * FROM stg_customers",
            bucket=GCS_BUCKET,
            filename="staging/stg_customers_{}.parquet",
            export_format="PARQUET",
            use_server_side_cursor=True,
        )

        load_stg_customers_bq = GCSToBigQueryOperator(
            task_id="load_stg_customers_to_bigquery",
            bucket=GCS_BUCKET,
            source_objects=["staging/stg_customers_*.parquet"],
            destination_project_dataset_table=f"{GCP_PROJECT_ID}.{BQ_STAGING_DATASET}.stg_customers",
            source_format="PARQUET",
            write_disposition="WRITE_TRUNCATE",
            autodetect=True,
        )

        # Set dependencies: export then load
        copy_stg_billing >> load_stg_billing_bq
        copy_stg_sessions >> load_stg_sessions_bq
        copy_stg_customers >> load_stg_customers_bq

    # ========================================================================
    # STAGE 4B: COPY TRANSFORMATION TABLES TO BIGQUERY
    # ========================================================================
    # Export transformation tables from PostgreSQL to GCS, then load to BigQuery.

    with TaskGroup("stage_4b_copy_transformations_to_bigquery") as copy_transformations:

        # List of transformation tables to copy
        transformation_tables = [
            ("agg_user_revenue", "agg_user_revenue"),
            ("agg_user_usage", "agg_user_usage"),
            ("agg_monthly_revenue", "agg_monthly_revenue"),
            ("agg_arpu", "agg_arpu"),
            ("agg_session_distribution", "agg_session_distribution"),
        ]

        for table_name, bq_table_name in transformation_tables:
            export_task = PostgresToGCSOperator(
                task_id=f"export_{table_name}_to_gcs",
                postgres_conn_id=POSTGRES_CONN_ID,
                sql=f"SELECT * FROM {table_name}",
                bucket=GCS_BUCKET,
                filename=f"staging/{table_name}_" + "{}.parquet",
                export_format="PARQUET",
                use_server_side_cursor=True,
            )

            load_task = GCSToBigQueryOperator(
                task_id=f"load_{table_name}_to_bigquery",
                bucket=GCS_BUCKET,
                source_objects=[f"staging/{table_name}_*.parquet"],
                destination_project_dataset_table=f"{GCP_PROJECT_ID}.{BQ_STAGING_DATASET}.{bq_table_name}",
                source_format="PARQUET",
                write_disposition="WRITE_TRUNCATE",
                autodetect=True,
            )

            export_task >> load_task

    # ========================================================================
    # STAGE 5: CREATE ANALYTICS TABLE IN BIGQUERY
    # ========================================================================
    # Create final analytics table combining all metrics.

    create_dw_analytics = BigQueryInsertJobOperator(
        task_id="create_dw_user_analytics",
        configuration={
            "query": {
                "query": f"""
                CREATE OR REPLACE TABLE `{GCP_PROJECT_ID}.{BQ_WAREHOUSE_DATASET}.dw_user_analytics` AS
                SELECT 
                    c.customer_id,
                    c.name as customer_name,
                    c.email,
                    c.country,
                    c.created_at as customer_since,
                    COALESCE(r.total_revenue, 0) as total_revenue,
                    COALESCE(r.transaction_count, 0) as total_transactions,
                    COALESCE(r.avg_transaction_amount, 0) as avg_transaction_amount,
                    COALESCE(u.total_data_used_mb, 0) as total_data_used_mb,
                    COALESCE(u.avg_data_per_session, 0) as avg_data_per_session,
                    COALESCE(u.session_count, 0) as total_sessions,
                    COALESCE(a.arpu, 0) as arpu,
                    COALESCE(d.pct_of_total_sessions, 0) as pct_of_total_sessions,
                    CURRENT_TIMESTAMP() as dw_loaded_at
                FROM `{GCP_PROJECT_ID}.{BQ_STAGING_DATASET}.stg_customers` c
                LEFT JOIN `{GCP_PROJECT_ID}.{BQ_STAGING_DATASET}.agg_user_revenue` r 
                    ON c.customer_id = r.customer_id
                LEFT JOIN `{GCP_PROJECT_ID}.{BQ_STAGING_DATASET}.agg_user_usage` u 
                    ON c.customer_id = u.customer_id
                LEFT JOIN `{GCP_PROJECT_ID}.{BQ_STAGING_DATASET}.agg_arpu` a 
                    ON c.customer_id = a.customer_id
                LEFT JOIN `{GCP_PROJECT_ID}.{BQ_STAGING_DATASET}.agg_session_distribution` d 
                    ON c.customer_id = d.customer_id
                WHERE c.customer_id IS NOT NULL;
                """,
                "useLegacySql": False,
            }
        },
        location="US",
    )

    create_dw_merged = BigQueryInsertJobOperator(
        task_id="create_dw_user_analytics_merged",
        configuration={
            "query": {
                "query": f"""
                CREATE OR REPLACE TABLE `{GCP_PROJECT_ID}.{BQ_WAREHOUSE_DATASET}.dw_user_analytics_merged` AS
                SELECT * FROM `{GCP_PROJECT_ID}.{BQ_WAREHOUSE_DATASET}.dw_user_analytics`;
                """,
                "useLegacySql": False,
            }
        },
        location="US",
    )

    # ========================================================================
    # STAGE 6: MONITORING & ALERTING (BigQuery)
    # ========================================================================
    # Run monitoring checks in parallel.

    with TaskGroup("stage_6_monitoring") as monitoring:

        check_late_arrivals = BigQueryInsertJobOperator(
            task_id="check_late_arrivals",
            configuration={
                "query": {
                    "query": f"""
                    SELECT 
                        COUNT(*) as late_record_count,
                        CURRENT_TIMESTAMP() as check_time
                    FROM `{GCP_PROJECT_ID}.{BQ_STAGING_DATASET}.stg_billing`
                    WHERE loaded_at > (CURRENT_TIMESTAMP() - INTERVAL 6 HOUR);
                    """,
                    "useLegacySql": False,
                }
            },
            location="US",
            trigger_rule=TriggerRule.ALL_DONE,
        )

        check_data_freshness = BigQueryInsertJobOperator(
            task_id="check_data_freshness",
            configuration={
                "query": {
                    "query": f"""
                    SELECT 
                        EXTRACT(HOUR FROM (CURRENT_TIMESTAMP() - MAX(dw_loaded_at))) as hours_since_update,
                        COUNT(*) as customer_count
                    FROM `{GCP_PROJECT_ID}.{BQ_WAREHOUSE_DATASET}.dw_user_analytics`;
                    """,
                    "useLegacySql": False,
                }
            },
            location="US",
            trigger_rule=TriggerRule.ALL_DONE,
        )

        check_quality_summary = BigQueryInsertJobOperator(
            task_id="check_quality_summary",
            configuration={
                "query": {
                    "query": f"""
                    SELECT 
                        COUNT(*) as total_customers,
                        COUNT(CASE WHEN total_revenue = 0 THEN 1 END) as zero_revenue_customers,
                        COUNT(CASE WHEN total_sessions = 0 THEN 1 END) as zero_session_customers,
                        CURRENT_TIMESTAMP() as check_time
                    FROM `{GCP_PROJECT_ID}.{BQ_WAREHOUSE_DATASET}.dw_user_analytics`;
                    """,
                    "useLegacySql": False,
                }
            },
            location="US",
            trigger_rule=TriggerRule.ALL_DONE,
        )

        # Run all monitoring checks in parallel
        [check_late_arrivals, check_data_freshness, check_quality_summary]

    # ========================================================================
    # TASK DEPENDENCIES & DAG STRUCTURE
    # ========================================================================
    # Define the order in which tasks complete by using the >> and << operators.
    # See: https://airflow.apache.org/docs/apache-airflow/stable/concepts/dags.html

    # Load source data first
    load_source_data >> quality_checks

    # Quality checks must pass before staging
    quality_checks >> quality_gate

    # Staging depends on quality gate
    quality_gate >> staging_layer

    # Transformations depend on staging
    staging_layer >> transformation_layer

    # Copy to BigQuery depends on transformations
    transformation_layer >> copy_to_bigquery

    # Copy transformations depends on staging copy
    copy_to_bigquery >> copy_transformations

    # Create analytics table depends on all copies
    copy_transformations >> create_dw_analytics

    # Create merged table depends on analytics table
    create_dw_analytics >> create_dw_merged

    # Monitoring depends on analytics table
    create_dw_merged >> monitoring

