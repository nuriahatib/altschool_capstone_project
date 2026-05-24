-- ============================================================================
-- STAGE 1: DATA QUALITY - QUARANTINE TABLE
-- ============================================================================
-- Purpose: Repository for records that fail data quality checks.
--
-- Strategy: Store entire problematic row as JSONB for forensic investigation.
-- Operations team can query this table to understand data quality issues and
-- trace them back to source system failures.
--
-- Columns:
-- - quarantine_id: Unique identifier for each quarantined record
-- - source_table: Which source table the record came from
-- - record_json: Entire row as JSON (preserves all data for investigation)
-- - violation_type: What quality check failed (null_id, duplicate_id, format, logic)
-- - violation_details: Specific details about the violation
-- - detected_at: When the violation was detected
-- - investigation_status: Track if issue has been investigated
--
-- Retention: Keep for 90 days for audit trail, then archive.
-- ============================================================================

CREATE TABLE IF NOT EXISTS quarantine_table (
    quarantine_id BIGSERIAL PRIMARY KEY,
    source_table VARCHAR(50) NOT NULL,
    record_json JSONB NOT NULL,
    violation_type VARCHAR(50) NOT NULL,
    violation_details TEXT,
    detected_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    investigation_status VARCHAR(20) DEFAULT 'PENDING',
    investigated_by VARCHAR(100),
    investigation_notes TEXT,
    resolved_at TIMESTAMP
);

-- Indexes for efficient querying
CREATE INDEX idx_quarantine_source_table ON quarantine_table(source_table);
CREATE INDEX idx_quarantine_detected_at ON quarantine_table(detected_at DESC);
CREATE INDEX idx_quarantine_violation_type ON quarantine_table(violation_type);
CREATE INDEX idx_quarantine_status ON quarantine_table(investigation_status);

-- Comments
COMMENT ON TABLE quarantine_table IS 'Repository for records that fail data quality checks. Used for forensic investigation.';
COMMENT ON COLUMN quarantine_table.quarantine_id IS 'Unique identifier for quarantined record';
COMMENT ON COLUMN quarantine_table.source_table IS 'Source table (billing_transactions, network_sessions, customers)';
COMMENT ON COLUMN quarantine_table.record_json IS 'Entire problematic row as JSONB for investigation';
COMMENT ON COLUMN quarantine_table.violation_type IS 'Type of violation (null_id, duplicate_id, format_error, logic_error)';
COMMENT ON COLUMN quarantine_table.violation_details IS 'Specific details about what failed';
COMMENT ON COLUMN quarantine_table.detected_at IS 'Timestamp when violation was detected';
COMMENT ON COLUMN quarantine_table.investigation_status IS 'Status of investigation (PENDING, IN_PROGRESS, RESOLVED, FALSE_POSITIVE)';

-- Cleanup policy: Archive records older than 90 days
-- SELECT * FROM quarantine_table WHERE detected_at < CURRENT_DATE - INTERVAL '90 days';

