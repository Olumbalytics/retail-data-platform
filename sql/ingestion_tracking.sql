
CREATE TABLE IF NOT EXISTS staging.pipeline_watermarks (
    table_name TEXT PRIMARY KEY,
    last_successful_updated_at TIMESTAMPTZ,
    last_loaded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_run_rows BIGINT NOT NULL DEFAULT 0
);
