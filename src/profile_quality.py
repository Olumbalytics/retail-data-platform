
from pathlib import Path

from sqlalchemy import inspect, text

from src.db import get_source_engine


SCHEMA = "shop"


def quote_identifier(connection, name):
    """Safely quote database names."""
    return connection.dialect.identifier_preparer.quote(name)


def profile_quality():
    engine = get_source_engine()
    report = []

    try:
        with engine.connect() as connection:
            inspector = inspect(connection)

            print("CONNECTED TO SUPABASE!")
            print("Starting data quality assessment...\n")

            tables = inspector.get_table_names(schema=SCHEMA)

            report.append("# Source Data Quality Assessment")
            report.append("")
            report.append("Schema: shop")
            report.append("")
            report.append("## 1. Primary Key Assessment")
            report.append("")

            for table in tables:
                print(f"Checking primary key: {table}")

                pk_info = inspector.get_pk_constraint(
                    table,
                    schema=SCHEMA
                )

                pk_columns = pk_info.get("constrained_columns") or []

                report.append(f"### {table}")
                report.append("")

                if not pk_columns:
                    report.append("WARNING: No primary key detected.")
                    report.append("")
                    continue

                report.append(
                    f"Primary key columns: {', '.join(pk_columns)}"
                )
                report.append("")

                table_name = quote_identifier(connection, table)
                schema_name = quote_identifier(connection, SCHEMA)

                quoted_columns = [
                    quote_identifier(connection, col)
                    for col in pk_columns
                ]

                # Check missing primary-key values
                null_conditions = " OR ".join(
                    f"{col} IS NULL" for col in quoted_columns
                )

                null_query = text(
                    f"""
                    SELECT COUNT(*)
                    FROM {schema_name}.{table_name}
                    WHERE {null_conditions}
                    """
                )

                null_count = connection.execute(
                    null_query
                ).scalar_one()

                # Check duplicate primary-key combinations
                group_columns = ", ".join(quoted_columns)

                duplicate_query = text(
                    f"""
                    SELECT COUNT(*)
                    FROM (
                        SELECT {group_columns}
                        FROM {schema_name}.{table_name}
                        GROUP BY {group_columns}
                        HAVING COUNT(*) > 1
                    ) duplicates
                    """
                )

                duplicate_count = connection.execute(
                    duplicate_query
                ).scalar_one()

                report.append(
                    f"- Rows with missing primary-key values: {null_count}"
                )

                report.append(
                    f"- Duplicate primary-key combinations: {duplicate_count}"
                )

                report.append("")

                print(
                    f"  Missing PK values: {null_count}"
                )

                print(
                    f"  Duplicate PK combinations: {duplicate_count}\n"
                )

            report.append("## 2. Foreign Key Assessment")
            report.append("")

            for table in tables:
                foreign_keys = inspector.get_foreign_keys(
                    table,
                    schema=SCHEMA
                )

                for fk_number, fk in enumerate(foreign_keys, start=1):
                    child_columns = fk.get("constrained_columns") or []
                    parent_table = fk.get("referred_table")
                    parent_columns = fk.get("referred_columns") or []

                    if (
                        not child_columns
                        or not parent_table
                        or not parent_columns
                    ):
                        continue

                    print(
                        f"Checking relationship: "
                        f"{table} -> {parent_table}"
                    )

                    child_table_sql = quote_identifier(
                        connection, table
                    )

                    parent_table_sql = quote_identifier(
                        connection, parent_table
                    )

                    schema_sql = quote_identifier(
                        connection, SCHEMA
                    )

                    child_columns_sql = [
                        quote_identifier(connection, col)
                        for col in child_columns
                    ]

                    parent_columns_sql = [
                        quote_identifier(connection, col)
                        for col in parent_columns
                    ]

                    join_conditions = " AND ".join(
                        f"child.{child_col} = parent.{parent_col}"
                        for child_col, parent_col in zip(
                            child_columns_sql,
                            parent_columns_sql
                        )
                    )

                    # Ignore child rows where the foreign key is NULL.
                    non_null_conditions = " AND ".join(
                        f"child.{col} IS NOT NULL"
                        for col in child_columns_sql
                    )

                    orphan_query = text(
                        f"""
                        SELECT COUNT(*)
                        FROM {schema_sql}.{child_table_sql} child
                        LEFT JOIN {schema_sql}.{parent_table_sql} parent
                            ON {join_conditions}
                        WHERE {non_null_conditions}
                          AND parent.{parent_columns_sql[0]} IS NULL
                        """
                    )

                    orphan_count = connection.execute(
                        orphan_query
                    ).scalar_one()

                    report.append(
                        f"### Relationship {fk_number}: "
                        f"{table} -> {parent_table}"
                    )

                    report.append("")

                    report.append(
                        f"- Child columns: {', '.join(child_columns)}"
                    )

                    report.append(
                        f"- Parent columns: {', '.join(parent_columns)}"
                    )

                    report.append(
                        f"- Orphan records: {orphan_count}"
                    )

                    report.append("")

                    print(
                        f"  Orphan records: {orphan_count}\n"
                    )

            output_file = Path("docs/source_quality.md")

            output_file.parent.mkdir(
                parents=True,
                exist_ok=True
            )

            output_file.write_text(
                "\n".join(report),
                encoding="utf-8"
            )

            print("DATA QUALITY ASSESSMENT COMPLETED!")
            print(f"Report saved: {output_file}")

    except Exception as error:
        print("\nDATA QUALITY ASSESSMENT FAILED!")
        print("Error:", error)

    finally:
        engine.dispose()


if __name__ == "__main__":
    profile_quality()
