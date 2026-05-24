-- ============================================================================
-- SOURCE TABLE: CUSTOMERS (CRM MASTER)
-- ============================================================================
-- Raw data from CRM system. Contains inconsistent formatting and missing values.
-- This is the source of truth for customer master data.
--
-- Issues in raw data:
-- - name has inconsistent capitalization (AMINU SULE, fatima bello, John Smith)
-- - email has mixed case (John.Smith@Gmail.com, FATIMA@YAHOO.COM)
-- - country may be NULL (legacy records from old system)
-- - created_at stored as text (not typed)
-- - No update_at timestamp (cannot detect profile changes)
-- - Duplicate customer_id values (data migration issues)
--
-- Staging layer (stg_customers) will standardize and deduplicate this data.
-- ============================================================================

CREATE TABLE IF NOT EXISTS src_customers (
    customer_id INTEGER PRIMARY KEY,
    name VARCHAR(255),
    email VARCHAR(255),
    country VARCHAR(100),
    created_at VARCHAR(50),
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE src_customers IS 'Raw customer master from CRM system. Contains formatting inconsistencies.';
COMMENT ON COLUMN src_customers.customer_id IS 'Unique customer identifier (primary key)';
COMMENT ON COLUMN src_customers.name IS 'Customer name with inconsistent capitalization';
COMMENT ON COLUMN src_customers.email IS 'Customer email with mixed case';
COMMENT ON COLUMN src_customers.country IS 'Customer country (may be NULL for legacy records)';
COMMENT ON COLUMN src_customers.created_at IS 'Customer registration timestamp as text (requires casting to TIMESTAMP)';

