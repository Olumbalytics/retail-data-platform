
from pathlib import Path
from datetime import datetime, timezone

from sqlalchemy import text
from src.db import get_source_engine


EXPECTED_TABLES = [
    "customers",
    "addresses",
    "categories",
    "products",
    "orders",
    "order_items",
    "payments"
]


def profile_source():

    engine = get_source_engine()
    report = []

    try:

        with engine.connect() as connection:

            print("CONNECTED TO SUPABASE!")
            print("Starting investigation...\n")

            # Find available tables
            tables_query = text("""
                SELECT table_name
                FROM information_schema.tables
                WHERE table_schema = 'shop'
                AND table_type = 'BASE TABLE'
                ORDER BY table_name
            """)

            available_tables = set(
                connection.execute(
                    tables_query
                ).scalars().all()
            )

            report.append("# Supabase Source Profile")
            report.append("")
            report.append(
                "Generated: " +
                datetime.now(timezone.utc).isoformat()
            )

            report.append("")
            report.append("## Table availability")
            report.append("")

            report.append(
                f"Expected tables: {len(EXPECTED_TABLES)}"
            )

            report.append(
                f"Tables found: {len(available_tables)}"
            )

            report.append("")
            report.append("## Record counts")
            report.append("")
            report.append("| Table | Records |")
            report.append("|---|---:|")

            # Count records in each table
            for table in EXPECTED_TABLES:

                print("Checking:", table)

                if table not in available_tables:

                    report.append(
                        f"| {table} | NOT FOUND |"
                    )

                    print("Table not found!\n")
                    continue

                count_query = text(
                    f"SELECT COUNT(*) FROM shop.{table}"
                )

                count = connection.execute(
                    count_query
                ).scalar_one()

                print("Records:", count)

                report.append(
                    f"| {table} | {count:,} |"
                )

            # Inspect columns
            report.append("")
            report.append("## Column information")
            report.append("")

            for table in EXPECTED_TABLES:

                if table not in available_tables:
                    continue

                print("Inspecting columns:", table)

                column_query = text("""
                    SELECT
                        column_name,
                        data_type,
                        is_nullable
                    FROM information_schema.columns
                    WHERE table_schema = 'shop'
                    AND table_name = :table_name
                    ORDER BY ordinal_position
                """)

                columns = connection.execute(
                    column_query,
                    {"table_name": table}
                ).fetchall()

                report.append(f"### {table}")
                report.append("")
                report.append(
                    "| Column | Data type | Nullable |"
                )
                report.append("|---|---|---|")

                for column in columns:

                    name = column[0]
                    data_type = column[1]
                    nullable = column[2]

                    report.append(
                        f"| {name} | {data_type} | {nullable} |"
                    )

                report.append("")

        # Save investigation report
        output_file = Path("docs/source_profile.md")

        output_file.write_text(
            "\n".join(report),
            encoding="utf-8"
        )

        print("\nINVESTIGATION COMPLETED!")
        print("Report saved:", output_file)

    except Exception as error:

        print("\nINVESTIGATION FAILED!")
        print("Error:", error)

    finally:

        engine.dispose()


if __name__ == "__main__":
    profile_source()
