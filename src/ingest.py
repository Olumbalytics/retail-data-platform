
from datetime import timedelta

from sqlalchemy import (
    MetaData,
    Table,
    Column,
    Text,
    DateTime,
    BigInteger,
    select,
    text,
    func
)

from sqlalchemy.dialects.postgresql import insert as pg_insert

from src.db import get_source_engine, get_warehouse_engine


SOURCE_SCHEMA = "shop"
STAGING_SCHEMA = "staging"

BATCH_SIZE = 500
LOOKBACK_MINUTES = 5

# These are the seven source tables and their primary keys.
TABLES = {
    "customers": "customer_id",
    "addresses": "address_id",
    "categories": "category_id",
    "products": "product_id",
    "orders": "order_id",
    "order_items": "order_item_id",
    "payments": "payment_id"
}


def create_watermark_table(engine):
    """Create the table that tracks successful ingestion."""

    metadata = MetaData()

    watermarks = Table(
        "pipeline_watermarks",
        metadata,
        Column("table_name", Text, primary_key=True),
        Column(
            "last_successful_updated_at",
            DateTime(timezone=True)
        ),
        Column(
            "last_loaded_at",
            DateTime(timezone=True),
            nullable=False,
            server_default=func.now()
        ),
        Column(
            "last_run_rows",
            BigInteger,
            nullable=False,
            server_default="0"
        ),
        schema=STAGING_SCHEMA
    )

    metadata.create_all(engine)

    return watermarks


def ingest_table(
    source_engine,
    warehouse_engine,
    watermarks,
    table_name,
    primary_key
):
    """Extract one source table and upsert it into staging."""

    print(f"\nStarting ingestion: {table_name}")

    total_rows = 0
    maximum_updated_at = None

    with warehouse_engine.begin() as warehouse_connection:

        # Get the last successful watermark.
        current_watermark = warehouse_connection.execute(
            select(watermarks.c.last_successful_updated_at)
            .where(watermarks.c.table_name == table_name)
        ).scalar_one_or_none()

        # Reflect the existing staging table.
        target = Table(
            table_name,
            MetaData(),
            schema=STAGING_SCHEMA,
            autoload_with=warehouse_connection
        )

        # Connect to Supabase.
        with source_engine.connect() as source_connection:

            # First run: extract every record.
            if current_watermark is None:

                source_query = text(
                    f"""
                    SELECT *
                    FROM {SOURCE_SCHEMA}.{table_name}
                    ORDER BY updated_at, {primary_key}
                    """
                )

                result = source_connection.execution_options(
                    stream_results=True
                ).execute(source_query)

            # Later runs: recheck a five-minute lookback window.
            else:

                extraction_start = (
                    current_watermark
                    - timedelta(minutes=LOOKBACK_MINUTES)
                )

                source_query = text(
                    f"""
                    SELECT *
                    FROM {SOURCE_SCHEMA}.{table_name}
                    WHERE updated_at >= :watermark
                    ORDER BY updated_at, {primary_key}
                    """
                )

                result = source_connection.execution_options(
                    stream_results=True
                ).execute(
                    source_query,
                    {"watermark": extraction_start}
                )

            source_columns = list(result.keys())

            # Confirm that all source columns exist in staging.
            missing_columns = [
                column
                for column in source_columns
                if column not in target.c
            ]

            if missing_columns:
                raise ValueError(
                    f"Missing staging columns in {table_name}: "
                    f"{missing_columns}"
                )

            # Prepare columns to update when a primary key already exists.
            update_columns = {
                column: None
                for column in source_columns
                if column != primary_key
            }

            if "ingested_at" in target.c:
                update_columns["ingested_at"] = func.now()

            # Read and load records in batches.
            while True:

                batch = result.mappings().fetchmany(BATCH_SIZE)

                if not batch:
                    break

                records = [
                    dict(row)
                    for row in batch
                ]

                # Track the newest updated_at value.
                for record in records:

                    record_timestamp = record["updated_at"]

                    if (
                        maximum_updated_at is None
                        or record_timestamp > maximum_updated_at
                    ):
                        maximum_updated_at = record_timestamp

                # Insert new rows or update existing rows.
                insert_statement = pg_insert(target).values(records)

                conflict_updates = {
                    column: insert_statement.excluded[column]
                    for column in source_columns
                    if column != primary_key
                }

                if "ingested_at" in target.c:
                    conflict_updates["ingested_at"] = func.now()

                upsert_statement = (
                    insert_statement.on_conflict_do_update(
                        index_elements=[target.c[primary_key]],
                        set_=conflict_updates
                    )
                )

                warehouse_connection.execute(upsert_statement)

                total_rows += len(records)

                print(
                    f"  Processed {total_rows} records..."
                )

        # Preserve the newest successful watermark.
        new_watermark = current_watermark

        if (
            maximum_updated_at is not None
            and (
                new_watermark is None
                or maximum_updated_at > new_watermark
            )
        ):
            new_watermark = maximum_updated_at

        # Save the watermark in the same transaction as the data.
        watermark_statement = pg_insert(watermarks).values(
            table_name=table_name,
            last_successful_updated_at=new_watermark,
            last_loaded_at=func.now(),
            last_run_rows=total_rows
        )

        watermark_update = watermark_statement.on_conflict_do_update(
            index_elements=[watermarks.c.table_name],
            set_={
                "last_successful_updated_at": new_watermark,
                "last_loaded_at": func.now(),
                "last_run_rows": total_rows
            }
        )

        warehouse_connection.execute(watermark_update)

    print(
        f"Completed {table_name}: {total_rows} rows processed."
    )


def main():

    source_engine = get_source_engine()
    warehouse_engine = get_warehouse_engine()

    try:

        print("RETAIL DATA INGESTION STARTED")
        print("--------------------------------")

        # Create the ingestion tracking table if it does not exist.
        watermarks = create_watermark_table(warehouse_engine)

        # Process each source table one at a time.
        for table_name, primary_key in TABLES.items():

            ingest_table(
                source_engine,
                warehouse_engine,
                watermarks,
                table_name,
                primary_key
            )

        print("\n--------------------------------")
        print("ALL TABLES INGESTED SUCCESSFULLY!")
        print("--------------------------------")

    except Exception as error:

        print("\nINGESTION FAILED!")
        print("Error:", error)

        raise

    finally:

        source_engine.dispose()
        warehouse_engine.dispose()


if __name__ == "__main__":
    main()
