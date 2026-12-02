import pandas as pd
from sqlalchemy import text
from db import source_engine, with_retry
from logger import get_logger

logger = get_logger()

@with_retry(max_attempts=3, delay_seconds=5)
def extract_full(table_name: str) -> pd.DataFrame:
    logger.info(f"Extracting full table: shop.{table_name}")
    query = text(f"SELECT * FROM shop.{table_name};")
    with source_engine.connect() as conn:
        df = pd.read_sql(query, conn)
    logger.info(f"Extracted {len(df):,} rows from shop.{table_name}")
    return df

@with_retry(max_attempts=3, delay_seconds=5)
def extract_incremental_chunks(table_name: str, last_updated_at, chunksize: int = 10000):
    logger.info(f"Extracting incremental rows from shop.{table_name} where updated_at > {last_updated_at}")
    query = text(f"""
        SELECT * FROM shop.{table_name}
        WHERE updated_at > :watermark
        ORDER BY updated_at ASC;
    """)
    with source_engine.connect() as conn:
        for chunk in pd.read_sql(query, conn, params={"watermark": last_updated_at}, chunksize=chunksize):
            yield chunk
