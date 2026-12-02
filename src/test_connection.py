from sqlalchemy import create_engine, text
from config import Config

TABLES = [
    "categories", "customers", "addresses", 
    "products", "orders", "order_items", "payments"
]

def verify_connections():
    src_engine = create_engine(Config.SOURCE_URL)
    with src_engine.connect() as conn:
        print("Connected to Supabase Source DB!\n")
        for table in TABLES:
            count = conn.execute(text(f"SELECT COUNT(*) FROM shop.{table};")).scalar()
            print(f"shop.{table:<15} -> {count:,} rows")

    wh_engine = create_engine(Config.WAREHOUSE_URL)
    with wh_engine.connect() as conn:
        db_name = conn.execute(text("SELECT current_database();")).scalar()
        print(f"\nConnected to Local Warehouse DB: {db_name}")

if __name__ == "__main__":
    verify_connections()
