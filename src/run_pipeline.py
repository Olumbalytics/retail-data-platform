
import logging
import shutil
import socket
import subprocess
import sys

from pathlib import Path
from uuid import uuid4

from sqlalchemy import text

from src.db import get_warehouse_engine


# =====================================================
# PROJECT CONFIGURATION
# =====================================================

PROJECT_ROOT = Path(__file__).resolve().parents[1]

DBT_PROJECT_DIR = PROJECT_ROOT / "retail_dbt"

CONSTRAINT_FILE = (
    PROJECT_ROOT / "sql" / "restore_analytics_constraints.sql"
)

LOG_DIRECTORY = PROJECT_ROOT / "logs"

LOG_FILE = LOG_DIRECTORY / "pipeline.log"


# =====================================================
# LOGGING CONFIGURATION
# =====================================================

def configure_logging():

    LOG_DIRECTORY.mkdir(
        parents=True,
        exist_ok=True
    )

    logging.basicConfig(
        level=logging.INFO,

        format=(
            "%(asctime)s | "
            "%(levelname)s | "
            "%(message)s"
        ),

        handlers=[
            logging.FileHandler(
                LOG_FILE,
                encoding="utf-8"
            ),

            logging.StreamHandler()
        ],

        force=True
    )


# =====================================================
# EXECUTE COMMANDS
# =====================================================

def run_command(step_name, command):

    logging.info("=" * 60)
    logging.info("STARTING: %s", step_name)

    result = subprocess.run(
        command,
        cwd=str(PROJECT_ROOT),
        capture_output=True,
        text=True
    )

    # Write command output into the pipeline log.
    if result.stdout:
        for line in result.stdout.splitlines():
            logging.info("[COMMAND] %s", line)

    if result.stderr:
        for line in result.stderr.splitlines():
            logging.warning("[COMMAND] %s", line)

    if result.returncode != 0:

        raise subprocess.CalledProcessError(
            result.returncode,
            command,
            output=result.stdout,
            stderr=result.stderr
        )

    logging.info("SUCCESS: %s", step_name)


# =====================================================
# DATABASE MONITORING: CREATE PIPELINE RUN
# =====================================================

def create_pipeline_run(engine, run_id):

    with engine.begin() as connection:

        connection.execute(

            text("""
                INSERT INTO ops.pipeline_runs (
                    run_id,
                    status,
                    current_step,
                    host_name
                )

                VALUES (
                    :run_id,
                    'RUNNING',
                    'Initializing pipeline',
                    :host_name
                )
            """),

            {
                "run_id": run_id,
                "host_name": socket.gethostname()
            }
        )

    logging.info(
        "Pipeline monitoring started. Run ID: %s",
        run_id
    )


# =====================================================
# DATABASE MONITORING: START PIPELINE STEP
# =====================================================

def start_pipeline_step(engine, run_id, step_name):

    with engine.begin() as connection:

        connection.execute(

            text("""
                INSERT INTO ops.pipeline_step_runs (
                    run_id,
                    step_name,
                    status
                )

                VALUES (
                    :run_id,
                    :step_name,
                    'RUNNING'
                )
            """),

            {
                "run_id": run_id,
                "step_name": step_name
            }
        )

        connection.execute(

            text("""
                UPDATE ops.pipeline_runs

                SET current_step = :step_name

                WHERE run_id = :run_id
            """),

            {
                "run_id": run_id,
                "step_name": step_name
            }
        )


# =====================================================
# DATABASE MONITORING: FINISH PIPELINE STEP
# =====================================================

def finish_pipeline_step(
    engine,
    run_id,
    step_name,
    status,
    error_message=None
):

    with engine.begin() as connection:

        connection.execute(

            text("""
                UPDATE ops.pipeline_step_runs

                SET
                    status = :status,
                    completed_at = CURRENT_TIMESTAMP,
                    error_message = :error_message

                WHERE run_id = :run_id
                  AND step_name = :step_name
            """),

            {
                "run_id": run_id,
                "step_name": step_name,
                "status": status,
                "error_message": error_message
            }
        )


# =====================================================
# MONITORED PIPELINE STEP
# =====================================================

def run_monitored_step(
    engine,
    run_id,
    step_name,
    operation
):

    logging.info("-" * 60)

    start_pipeline_step(
        engine,
        run_id,
        step_name
    )

    try:

        operation()

    except BaseException:

        finish_pipeline_step(
            engine,
            run_id,
            step_name,
            "FAILED",
            "Step failed. Inspect logs/pipeline.log."
        )

        raise

    else:

        finish_pipeline_step(
            engine,
            run_id,
            step_name,
            "SUCCESS"
        )

        logging.info(
            "MONITORED STEP SUCCESS: %s",
            step_name
        )


# =====================================================
# RESTORE ANALYTICS FOREIGN KEYS
# =====================================================

def restore_analytics_constraints(engine):

    if not CONSTRAINT_FILE.exists():

        raise FileNotFoundError(
            f"Constraint file not found: {CONSTRAINT_FILE}"
        )

    sql_script = CONSTRAINT_FILE.read_text(
        encoding="utf-8"
    )

    with engine.begin() as connection:

        connection.exec_driver_sql(sql_script)

    logging.info(
        "Analytics foreign keys restored successfully."
    )


# =====================================================
# UPDATE FINAL PIPELINE STATUS
# =====================================================

def finish_pipeline_run(
    engine,
    run_id,
    status,
    error_message=None
):

    with engine.begin() as connection:

        connection.execute(

            text("""
                UPDATE ops.pipeline_runs

                SET
                    status = :status,
                    completed_at = CURRENT_TIMESTAMP,
                    error_message = :error_message,
                    current_step = CASE
                        WHEN :status = 'SUCCESS' THEN NULL
                        ELSE current_step
                    END

                WHERE run_id = :run_id
            """),

            {
                "run_id": run_id,
                "status": status,
                "error_message": error_message
            }
        )


# =====================================================
# MAIN PIPELINE
# =====================================================

def main():

    configure_logging()

    logging.info("=" * 60)
    logging.info("RETAIL DATA PLATFORM PIPELINE STARTED")
    logging.info("=" * 60)

    engine = None
    run_id = str(uuid4())
    run_created = False

    try:

        # Validate project folders and executables.
        if not DBT_PROJECT_DIR.exists():

            raise FileNotFoundError(
                f"dbt project not found: {DBT_PROJECT_DIR}"
            )

        if not CONSTRAINT_FILE.exists():

            raise FileNotFoundError(
                f"Constraint file not found: {CONSTRAINT_FILE}"
            )

        dbt_executable = shutil.which("dbt")

        if dbt_executable is None:

            raise FileNotFoundError(
                "dbt was not found. Activate your virtual environment."
            )

        # Connect to the warehouse.
        engine = get_warehouse_engine()

        # Register the pipeline run.
        create_pipeline_run(
            engine,
            run_id
        )

        run_created = True

        # Define the pipeline operations.
        steps = [

            (
                "Python incremental ingestion",

                lambda: run_command(
                    "Python incremental ingestion",

                    [
                        sys.executable,
                        "-m",
                        "src.ingest"
                    ]
                )
            ),

            (
                "dbt staging refresh",

                lambda: run_command(
                    "dbt staging refresh",

                    [
                        dbt_executable,
                        "run",
                        "--select",
                        "path:models/staging",
                        "--threads",
                        "1",
                        "--project-dir",
                        str(DBT_PROJECT_DIR)
                    ]
                )
            ),

            (
                "dbt dimension refresh",

                lambda: run_command(
                    "dbt dimension refresh",

                    [
                        dbt_executable,
                        "run",
                        "--select",
                        "dim_customer",
                        "dim_product",
                        "dim_date",
                        "--threads",
                        "1",
                        "--project-dir",
                        str(DBT_PROJECT_DIR)
                    ]
                )
            ),

            (
                "Restore analytics constraints",

                lambda: restore_analytics_constraints(engine)
            ),

            (
                "dbt incremental fact processing",

                lambda: run_command(
                    "dbt incremental fact processing",

                    [
                        dbt_executable,
                        "run",
                        "--select",
                        "fact_order_items",
                        "fact_payments",
                        "--threads",
                        "1",
                        "--project-dir",
                        str(DBT_PROJECT_DIR)
                    ]
                )
            ),

            (
                "dbt data quality tests",

                lambda: run_command(
                    "dbt data quality tests",

                    [
                        dbt_executable,
                        "test",
                        "--project-dir",
                        str(DBT_PROJECT_DIR)
                    ]
                )
            )

        ]

        # Execute and monitor each operation.
        for step_name, operation in steps:

            run_monitored_step(
                engine,
                run_id,
                step_name,
                operation
            )

        # Mark the overall pipeline as successful.
        finish_pipeline_run(
            engine,
            run_id,
            "SUCCESS"
        )

        logging.info("=" * 60)
        logging.info("PIPELINE RUN ID: %s", run_id)
        logging.info("RETAIL DATA PLATFORM PIPELINE COMPLETED")
        logging.info("ALL PIPELINE STEPS PASSED")
        logging.info("=" * 60)

    except BaseException as error:

        logging.exception(
            "PIPELINE EXECUTION FAILED"
        )

        if run_created and engine is not None:

            try:

                safe_error = (
                    f"{type(error).__name__}: "
                    "Inspect logs/pipeline.log for details."
                )

                finish_pipeline_run(
                    engine,
                    run_id,
                    "FAILED",
                    safe_error
                )

            except Exception:

                logging.exception(
                    "Could not update pipeline failure status."
                )

        if isinstance(error, KeyboardInterrupt):
            raise SystemExit(130)

        raise SystemExit(1)

    finally:

        if engine is not None:
            engine.dispose()


# =====================================================
# EXECUTION ENTRY POINT
# =====================================================

if __name__ == "__main__":

    main()
