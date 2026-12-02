from datetime import datetime, timezone
import pandas as pd
from sqlalchemy import text
from db import warehouse_engine, with_retry
from logger import get_logger

logger = get_logger()
DEFAULT_WATERMARK = datetime(1970, 1, 1, tzinfo=timezone.utc)

def get_watermark(table_name: str):
    query = text("SELECT last_updated_at FROM staging.etl_watermarks WHERE table_name = :tbl;")
    with warehouse_engine.connect() as conn:
        val = conn.execute(query, {"tbl": table_name}).scalar()
    return val if val is not None else DEFAULT_WATERMARK

def update_watermark(conn, table_name: str, new_watermark, rows_loaded: int):
    sql = text("""
        INSERT INTO staging.etl_watermarks (table_name, last_updated_at, rows_loaded, updated_at)
        VALUES (:tbl, :wm, :rows, NOW())
        ON CONFLICT (table_name) DO UPDATE SET
            last_updated_at = EXCLUDED.last_updated_at,
            rows_loaded = EXCLUDED.rows_loaded,
            updated_at = NOW();
    """)
    conn.execute(sql, {"tbl": table_name, "wm": new_watermark, "rows": rows_loaded})

@with_retry(max_attempts=3, delay_seconds=5)
def load_full(table_name: str, df: pd.DataFrame):
    if df.empty:
        logger.info(f"No rows to load for staging.{table_name}")
        return
    with warehouse_engine.begin() as conn:
        conn.execute(text(f"TRUNCATE TABLE staging.{table_name};"))
    df.to_sql(table_name, warehouse_engine, schema="staging", if_exists="append", index=False)
    logger.info(f"Loaded {len(df):,} rows into staging.{table_name} (full refresh)")

@with_retry(max_attempts=3, delay_seconds=5)
def upsert_chunk(table_name: str, pk_col: str, df: pd.DataFrame):
    if df.empty:
        return
    cols = list(df.columns)
    col_names = ", ".join(cols)
    placeholders = ", ".join([f":{c}" for c in cols])
    updates = ", ".join([f"{c} = EXCLUDED.{c}" for c in cols if c != pk_col])

    upsert_sql = text(f"""
        INSERT INTO staging.{table_name} ({col_names})
        VALUES ({placeholders})
        ON CONFLICT ({pk_col}) DO UPDATE SET {updates};
    """)
    records = df.where(pd.notnull(df), None).to_dict(orient="records")
    with warehouse_engine.begin() as conn:
        conn.execute(upsert_sql, records)
