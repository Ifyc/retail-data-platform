from sqlalchemy import create_engine, text
from config import Config

TABLES = [
    "categories", "customers", "addresses", 
    "products", "orders", "order_items", "payments"
]

def test_and_explore():
    engine = create_engine(Config.SOURCE_URL)
    with engine.connect() as conn:
        print("✅ Connected to Supabase source DB!\n")
        for table in TABLES:
            count = conn.execute(text(f"SELECT COUNT(*) FROM shop.{table};")).scalar()
            print(f"shop.{table:<15} -> {count:,} rows")

if __name__ == "__main__":
    test_and_explore()
