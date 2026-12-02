import time
from db import warehouse_engine
from extract import extract_full, extract_incremental_chunks
from load import get_watermark, update_watermark, load_full, upsert_chunk
from logger import get_logger

logger = get_logger()

FULL_LOAD_TABLES = [
    "categories",
    "customers",
    "addresses",
    "products",
]

INCREMENTAL_TABLES = {
    "orders": "order_id",
    "order_items": "order_item_id",
    "payments": "payment_id",
}

def run_pipeline():
    start_time = time.time()
    logger.info("=== Starting Retail ETL Pipeline ===")

    # 1. Full Refresh for Small Dimension Tables
    for table in FULL_LOAD_TABLES:
        df = extract_full(table)
        load_full(table, df)

    # 2. Incremental Watermark Load for Large/Changing Tables
    for table, pk_col in INCREMENTAL_TABLES.items():
        watermark = get_watermark(table)
        total_rows = 0
        max_updated_at = watermark

        for chunk in extract_incremental_chunks(table, watermark, chunksize=10000):
            if chunk.empty:
                continue
            upsert_chunk(table, pk_col, chunk)
            total_rows += len(chunk)
            chunk_max = chunk["updated_at"].max()
            if chunk_max > max_updated_at:
                max_updated_at = chunk_max


        if total_rows > 0:
            with warehouse_engine.begin() as conn:
                update_watermark(conn, table, max_updated_at, total_rows)
            logger.info(f"Upserted {total_rows:,} rows into staging.{table} (new watermark: {max_updated_at})")
        else:
            logger.info(f"No new or updated rows for staging.{table}")

    elapsed = round(time.time() - start_time, 2)
    logger.info(f"=== Pipeline Completed Successfully in {elapsed}s ===")

if __name__ == "__main__":
    run_pipeline()
