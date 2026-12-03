import os
from dotenv import load_dotenv

load_dotenv()


def get_required_env(name):
    value = os.getenv(name)

    if not value:
        raise ValueError(
            f"Missing environment variable: {name}"
        )

    return value


def get_warehouse_config():
    return {
        "host": get_required_env("WAREHOUSE_DB_HOST"),
        "port": int(get_required_env("WAREHOUSE_DB_PORT")),
        "database": get_required_env("WAREHOUSE_DB_NAME"),
        "user": get_required_env("WAREHOUSE_DB_USER"),
        "password": get_required_env("WAREHOUSE_DB_PASSWORD")
    }


def get_source_config():
    return {
        "host": get_required_env("SOURCE_DB_HOST"),
        "port": int(get_required_env("SOURCE_DB_PORT")),
        "database": get_required_env("SOURCE_DB_NAME"),
        "user": get_required_env("SOURCE_DB_USER"),
        "password": get_required_env("SOURCE_DB_PASSWORD")
    }