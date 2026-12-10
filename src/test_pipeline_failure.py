
from uuid import uuid4

from src.db import get_warehouse_engine

from src.run_pipeline import (
    configure_logging,
    create_pipeline_run,
    run_monitored_step,
    finish_pipeline_run
)


def simulate_failure():

    raise RuntimeError("SIMULATED_PIPELINE_FAILURE")


def main():

    configure_logging()

    engine = get_warehouse_engine()

    run_id = str(uuid4())

    try:

        # Create a new monitoring record.
        create_pipeline_run(
            engine,
            run_id
        )

        try:

            # Run a deliberately failing test step.
            run_monitored_step(
                engine,
                run_id,
                "CONTROLLED FAILURE TEST",
                simulate_failure
            )

        except RuntimeError as error:

            if str(error) != "SIMULATED_PIPELINE_FAILURE":

                finish_pipeline_run(
                    engine,
                    run_id,
                    "FAILED",
                    "Unexpected error during failure simulation."
                )

                raise

            # Mark the overall test run as failed.
            finish_pipeline_run(
                engine,
                run_id,
                "FAILED",
                "Intentional failure simulation. Monitoring test."
            )

            print("\nCONTROLLED FAILURE TEST COMPLETED")
            print("Pipeline status: FAILED (expected)")
            print("Step status: FAILED (expected)")
            print(f"Test Run ID: {run_id}")

        else:

            finish_pipeline_run(
                engine,
                run_id,
                "FAILED",
                "Failure simulation did not raise the expected error."
            )

            raise RuntimeError(
                "The controlled failure was not triggered."
            )

    finally:

        engine.dispose()


if __name__ == "__main__":

    main()
