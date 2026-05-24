# 📡 DataTel Communications: Automated Telecom Data Pipeline

**AltSchool of Data Engineering - Karatu 2025 Third Semester Capstone Project**
**Student Name:** Nuria Hatibu
**Student ID:** ALT/SOD/025/3085
**Program:** Altschool Diploma in Data Engineering

---

## 📖 Project Overview

DataTel Communications, a mid-sized telecom operator in Nigeria, generates millions of daily records across its Billing, Network, and CRM systems. Because these systems operate independently, the raw data suffers from missing values, inconsistent formatting, duplicate records, and untyped timestamps.

This project implements an **Automated, SQL-first Data Pipeline** orchestrated by **Apache Airflow**. The pipeline ingests raw operational data, strictly enforces data quality, normalizes the data into a staging layer, transforms it into business-level aggregates, and loads it into a centralized Data Warehouse table (`dw_user_analytics`).

This unified warehouse powers three core business operations:

1. **Customer Analytics:** Identifying high-value users and engagement metrics.
2. **Churn Risk Detection:** Flagging inactivity before subscription cancellation.
3. **Revenue Operations:** Surfacing mismatches between data consumption and billed amounts.

---

## 🛠️ Technology Stack

* **Orchestration:** Apache Airflow (Python)
* **Transformations & Logic:** SQL (PostgreSQL dialect)
* **Database / Data Warehouse:** Supabase (PostgreSQL)
* **Architecture:** Multi-Stage ELT (Extract, Load, Transform), Incremental Loading, Idempotent DAGs.

---

## 🏗️ Pipeline Architecture (The 5 Stages)

### Stage 1: Data Quality Checks & Quarantine

Before any data moves, the pipeline runs validation checks against the raw tables. It detects:

* `NULL` primary keys (`transaction_id`, `session_id`).
* Duplicate primary keys resulting from system retries.
**Action:** Bad records are pushed to a `quarantine_table` alongside their JSON representation and detection timestamp. An Airflow `SQLCheckOperator` acts as a quality gate, halting the pipeline if bad records are found for that day, protecting downstream data integrity.

### Stage 2: Staging Layer (Incremental)

Produces clean, typed, and deduplicated copies of the source tables (`stg_billing`, `stg_sessions`, `stg_customers`).

* **Deduplication:** Utilizes CTEs and `ROW_NUMBER() OVER(PARTITION BY id ORDER BY time DESC)` to deterministically keep only the most recent system update for any given event.
* **Cleaning:** Standardizes capitalization using `INITCAP()`, lowercases emails, replaces `NULL` numeric values with `0`, and explicitly casts strings to proper `TIMESTAMP` types.

### Stage 3: Transformation Layer

Calculates focused business aggregates from the staging layer:

* `agg_user_revenue`: Total revenue and transaction count.
* `agg_user_usage`: Total data consumed and average session duration.
* `agg_monthly_revenue`: Calendar month revenue bucketing.
* `agg_arpu`: Average Revenue Per User (safely handling division-by-zero risks).
* `session_buckets` & `agg_session_distribution`: Classifies session lengths (short, medium, long).

### Stage 4: Data Warehouse Table (`dw_user_analytics`)

A single, wide denormalized table joining all transformation outputs. It uses `stg_customers` as the spine (via `LEFT JOIN`), ensuring every registered customer appears in the final dashboard, even if they lack billing or network history. Missing metrics are safely defaulted to `0` using `COALESCE`.

### Stage 5: Airflow Orchestration

A robust DAG (`telecom_data_pipeline.py`) that executes the SQL files. It features:

* **TaskGroups:** For clean UI visualization and logical grouping.
* **Incremental Processing:** Uses Airflow's `{{ ds }}` template to process only the current day's events.
* **Idempotency:** Safe to rerun for the same day without duplicating aggregate data.

---

## 📂 Repository Structure

```text
├── dags/
│   └── telecom_data_pipeline.py       # Main Airflow DAG
├── sql/
│   ├── quarantine_table_ddl.sql       # DDL for quarantine table
│   ├── detect_null_trxn_ids_billing.sql # Stage 1: DQ Checks
│   ├── detect_null_session_id_network.sql
│   ├── detect_dups_trxn_ids_billing.sql
│   ├── detect_dups_session_id_network.sql
│   ├── halt_pipeline.sql              # Stage 1: Airflow Quality Gate
│   ├── stg_customers.sql              # Stage 2: Staging
│   ├── stg_billing.sql
│   ├── stg_sessions.sql
│   ├── agg_user_revenue.sql           # Stage 3: Transformations
│   ├── agg_user_usage.sql
│   ├── agg_monthly_revenue.sql
│   ├── agg_arpu.sql
│   ├── session_buckets.sql
│   ├── agg_session_distribution.sql
│   └── dw_user_analytics.sql          # Stage 4: Warehouse Load
└── README.md

```

---

## 📝 Discussion Questions & Architecture Justifications

**1. The staging layer must be incremental. Walk through your chosen strategy: what defines the boundary between “already loaded” and “new”? What happens to a record that arrives two days late?**

> The boundary is defined by Airflow's logical execution date (`{{ ds }}`). The pipeline queries the raw tables using `WHERE CAST(transaction_date AS DATE) = '{{ ds }}'`. If a record arrives two days late, the daily incremental run will miss it because its timestamp falls outside the current window. To resolve this in production, we would either need a periodic backfill DAG or switch the filter to rely on an `updated_at` system timestamp rather than the business event date.

**2. Aggregation tables like `agg_user_revenue` summarise the entire history of a customer, not just today’s data. How does your incremental strategy keep these tables correct without rebuilding them from scratch every day?**

> To keep aggregations correct efficiently, a **Merge/Upsert** pattern is required. The daily run computes only the revenue generated on `{{ ds }}`. It then `MERGE`s this into the permanent aggregation table matching on `customer_id`. If the ID exists, it updates (`total_revenue = total_revenue + today_revenue`); if it does not, it inserts the new customer record.

**3. `stg_customers` has no reliable activity timestamp to use as an incremental filter. How did you handle its loading strategy, and why?**

> I handled `stg_customers` using a **Full Refresh** (Truncate and Load) strategy. Given the scale (100,000 records), a full refresh is computationally inexpensive. It ensures that any late-arriving CRM updates (like name spelling corrections or email updates) are fully synchronized every day without requiring complex Change Data Capture (CDC) logic.

**4. The BigQuery (Warehouse) final table must support both new and returning customers. What write pattern did you choose and what would break if you used a simple overwrite instead?**

> The optimal write pattern is `MERGE` (Upsert). If I used a simple `INSERT OVERWRITE`, the pipeline would erase all historical user analytics every night, leaving the business with a dashboard that *only* shows the exact revenue and sessions that occurred on the current day, effectively destroying the Lifetime Value (LTV) and historical context of every customer.

**5. If the billing source system sends data six hours late one night, how does your pipeline behave? What would you add to detect and alert on this scenario?**

> The pipeline would run at its scheduled time, process `0` records for billing, and complete successfully, resulting in a silent data failure. To prevent this, I would add an Airflow `ExternalTaskSensor` or a custom `SqlSensor` at the start of the DAG that waits for a minimum row count threshold (or a "load complete" flag) in the raw database before allowing the pipeline to proceed.

**6. A customer appears in `src_billing_transactions` but has no record in `src_customers`. Trace exactly what happens to their data through every stage of your pipeline. Is the outcome acceptable?**

> The data passes Stage 1 (as the IDs are valid), gets staged in `stg_billing`, and their revenue gets calculated in `agg_user_revenue`. However, because `dw_user_analytics` uses a `LEFT JOIN` starting from `stg_customers` (the spine), this customer will be entirely **dropped** from the final warehouse table. This outcome is **unacceptable** because it hides actual collected revenue. To fix this, a `FULL OUTER JOIN` should be used, assigning a dummy value (e.g., "Unknown Customer") to the CRM fields for missing entries.

**7. The churn risk rule flags customers with fewer than 5 sessions and less than ₦1,000 in revenue. A customer who registered yesterday would always be flagged. What data is already available in your pipeline to fix this, and what change would you make?**

> The pipeline already extracts `created_at` from the CRM and casts it to `customer_since` in the staging layer. To prevent falsely flagging brand-new customers, we simply add a tenure condition to the logic using the current date: `WHERE total_sessions < 5 AND total_revenue < 1000 AND CURRENT_DATE - CAST(customer_since AS DATE) > 30`.
