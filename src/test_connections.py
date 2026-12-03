from sqlalchemy import text

from src.db import get_warehouse_engine


def test_warehouse_connection():

    engine = get_warehouse_engine()

    try:

        with engine.connect() as connection:

            result = connection.execute(
                text("""
                    SELECT
                        current_database(),
                        current_user
                """)
            )

            database, user = result.fetchone()

            print("CONNECTION SUCCESSFUL!")
            print("Database:", database)
            print("User:", user)

            schemas = connection.execute(
                text("""
                    SELECT schema_name
                    FROM information_schema.schemata
                    WHERE schema_name IN (
                        'staging',
                        'analytics'
                    )
                    ORDER BY schema_name
                """)
            ).scalars().all()

            print("Available schemas:", schemas)

    except Exception as error:

        print("CONNECTION FAILED!")
        print("Error:", error)

    finally:

        engine.dispose()


if __name__ == "__main__":
    test_warehouse_connection()