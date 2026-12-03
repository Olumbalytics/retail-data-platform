from sqlalchemy import create_engine, URL

from src.config import (
    get_warehouse_config,
    get_source_config
)


def get_warehouse_engine():

    config = get_warehouse_config()

    url = URL.create(
        drivername="postgresql+psycopg2",
        username=config["user"],
        password=config["password"],
        host=config["host"],
        port=config["port"],
        database=config["database"]
    )

    return create_engine(
        url,
        pool_pre_ping=True
    )


def get_source_engine():

    config = get_source_config()

    url = URL.create(
        drivername="postgresql+psycopg2",
        username=config["user"],
        password=config["password"],
        host=config["host"],
        port=config["port"],
        database=config["database"]
    )

    return create_engine(
        url,
        connect_args={
            "sslmode": "require",
            "connect_timeout": 10
        },
        pool_pre_ping=True,
        pool_size=1,
        max_overflow=0
    )