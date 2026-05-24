CREATE TABLE IF NOT EXISTS quarantine_table (
    record_json JSONB,
    source TEXT,
    detected_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

