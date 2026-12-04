from sqlalchemy import text

from src.db import get_source_engine


def test_source_connection():

    engine = get_source_engine()

    try:

        with engine.connect() as connection:

            print("Connecting to Supabase...")

            # 1. Check the database and username
            result = connection.execute(
                text("""
                    SELECT
                        current_database(),
                        current_user
                """)
            )

            database, user = result.fetchone()

            print("\nCONNECTION SUCCESSFUL!")
            print("Database:", database)
            print("User:", user)

            # 2. Check whether we can read customers
            customer_count = connection.execute(
                text("""
                    SELECT COUNT(*)
                    FROM shop.customers
                """)
            ).scalar_one()

            print(
                "\nCustomers available:",
                customer_count
            )

            # 3. Find the seven source tables
            tables = connection.execute(
                text("""
                    SELECT table_name
                    FROM information_schema.tables
                    WHERE table_schema = 'shop'
                    AND table_type = 'BASE TABLE'
                    ORDER BY table_name
                """)
            ).scalars().all()

            print("\nTables found in shop:")

            for table in tables:
                print("-", table)

    except Exception as error:

        print("\nCONNECTION FAILED!")
        print("Error:", error)

    finally:

        engine.dispose()


if __name__ == "__main__":
    test_source_connection()