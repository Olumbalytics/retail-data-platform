
-- =====================================================
-- RETAIL DATA PLATFORM: PIPELINE MONITORING
-- =====================================================

CREATE SCHEMA IF NOT EXISTS ops;


-- 1. PIPELINE EXECUTION HISTORY

CREATE TABLE IF NOT EXISTS ops.pipeline_runs (

    run_id UUID PRIMARY KEY,

    started_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    completed_at TIMESTAMPTZ,

    status TEXT NOT NULL
        CHECK (
            status IN ('RUNNING', 'SUCCESS', 'FAILED')
        ),

    current_step TEXT,

    error_message TEXT,

    host_name TEXT

);


-- 2. INDIVIDUAL PIPELINE STEP HISTORY

CREATE TABLE IF NOT EXISTS ops.pipeline_step_runs (

    step_run_id BIGINT
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    run_id UUID NOT NULL
        REFERENCES ops.pipeline_runs(run_id),

    step_name TEXT NOT NULL,

    status TEXT NOT NULL
        CHECK (
            status IN ('RUNNING', 'SUCCESS', 'FAILED')
        ),

    started_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    completed_at TIMESTAMPTZ,

    error_message TEXT,

    CONSTRAINT pipeline_step_runs_unique
        UNIQUE (run_id, step_name)

);


-- 3. INDEXES FOR MONITORING QUERIES

CREATE INDEX IF NOT EXISTS idx_pipeline_runs_started_at
ON ops.pipeline_runs(started_at DESC);


CREATE INDEX IF NOT EXISTS idx_pipeline_runs_status
ON ops.pipeline_runs(status);


CREATE INDEX IF NOT EXISTS idx_pipeline_step_runs_run_id
ON ops.pipeline_step_runs(run_id);


CREATE INDEX IF NOT EXISTS idx_pipeline_step_runs_status
ON ops.pipeline_step_runs(status);
