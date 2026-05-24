-- ============================================================================
-- STAGE 2: STAGING LAYER - CUSTOMERS (CRM MASTER)
-- ============================================================================
-- Purpose: Clean, standardized copy of customer master data.
--
-- Transformations:
-- 1. Name Standardization: INITCAP(TRIM(name))
--    Rationale: Consistent title case (John Smith, not JOHN SMITH or john smith)
--
-- 2. Email Normalization: LOWER(TRIM(email))
--    Rationale: Email addresses are case-insensitive; normalize to lowercase
--
-- 3. Country Filling: COALESCE(country, 'Nigeria')
--    Rationale: Legacy records have NULL country; default to Nigeria (primary market)
--
-- 4. Type Casting: created_at text → TIMESTAMP
--    Rationale: Enable date filtering and cohort analysis
--
-- 5. Loading Strategy: FULL REFRESH DAILY
--    Rationale: No update_at timestamp exists; cannot filter incrementally
--    Risk: Missing profile changes (name corrections, email updates)
--    Mitigation: Full refresh cost (100K records) << risk of stale profiles
--
-- 6. Deduplication: Keep first occurrence by customer_id
--    Rationale: customer_id is primary key; duplicates are data migration errors
--
-- Output: Clean, standardized customer dimensions ready for warehouse join
-- ============================================================================

DROP TABLE IF EXISTS staging.stg_customers CASCADE;

CREATE TABLE staging.stg_customers AS
SELECT 
    customer_id,
    INITCAP(TRIM(name)) as name,
    LOWER(TRIM(email)) as email,
    COALESCE(country, 'Nigeria') as country,
    CAST(created_at AS TIMESTAMP) as created_at,
    CURRENT_TIMESTAMP as loaded_at
FROM src_customers
WHERE customer_id IS NOT NULL
  AND name IS NOT NULL
  AND email IS NOT NULL;

-- Remove duplicates (keep first by customer_id)
DELETE FROM staging.stg_customers c1
WHERE ctid NOT IN (
    SELECT MIN(ctid)
    FROM staging.stg_customers c2
    WHERE c1.customer_id = c2.customer_id
);

-- Indexes for efficient querying
CREATE UNIQUE INDEX idx_stg_customers_pk ON staging.stg_customers(customer_id);
CREATE INDEX idx_stg_customers_email ON staging.stg_customers(email);
CREATE INDEX idx_stg_customers_country ON staging.stg_customers(country);

-- Comments
COMMENT ON TABLE staging.stg_customers IS 'Clean, standardized customer master. Full refresh daily (no update_at timestamp in source).';
COMMENT ON COLUMN staging.stg_customers.customer_id IS 'Unique customer identifier (primary key, deduplicated)';
COMMENT ON COLUMN staging.stg_customers.name IS 'Customer name (standardized to title case)';
COMMENT ON COLUMN staging.stg_customers.email IS 'Customer email (normalized to lowercase)';
COMMENT ON COLUMN staging.stg_customers.country IS 'Customer country (NULL replaced with Nigeria)';
COMMENT ON COLUMN staging.stg_customers.created_at IS 'Customer registration timestamp (cast from text to TIMESTAMP)';

