from sqlalchemy import create_engine, text
from config import Config

EXPLORATION_QUERIES = {
    "1. Duplicate Customer Emails": """
        SELECT LOWER(TRIM(email)) AS clean_email, COUNT(*) 
        FROM shop.customers 
        GROUP BY 1 HAVING COUNT(*) > 1 LIMIT 10;
    """,
    "2. Missing Customer Info (Nulls)": """
        SELECT 
            COUNT(*) FILTER (WHERE email IS NULL OR TRIM(email) = '') AS missing_email,
            COUNT(*) FILTER (WHERE phone IS NULL OR TRIM(phone) = '') AS missing_phone,
            COUNT(*) FILTER (WHERE first_name IS NULL OR last_name IS NULL) AS missing_name
        FROM shop.customers;
    """,
    "3. Inconsistent Text Casing (Order Status)": """
        SELECT status, COUNT(*) FROM shop.orders GROUP BY status ORDER BY count DESC;
    """,
    "4. Payment Status & Method Variations": """
        SELECT payment_method, payment_status, COUNT(*) 
        FROM shop.payments GROUP BY 1, 2 ORDER BY 1, 3 DESC;
    """,
    "5. Invalid Numbers in Products": """
        SELECT COUNT(*) FILTER (WHERE unit_price <= 0) AS invalid_price,
               COUNT(*) FILTER (WHERE cost_price < 0) AS negative_cost,
               COUNT(*) FILTER (WHERE cost_price > unit_price) AS selling_at_loss
        FROM shop.products;
    """,
    "6. Invalid Numbers in Order Items": """
        SELECT COUNT(*) FILTER (WHERE quantity <= 0) AS invalid_qty,
               COUNT(*) FILTER (WHERE unit_price <= 0) AS invalid_price,
               COUNT(*) FILTER (WHERE discount_pct < 0 OR discount_pct > 100) AS invalid_discount
        FROM shop.order_items;
    """,
    "7. Inconsistent Country Names in Addresses": """
        SELECT country, COUNT(*) FROM shop.addresses GROUP BY country ORDER BY count DESC;
    """
}

def run_exploration():
    engine = create_engine(Config.SOURCE_URL)
    with engine.connect() as conn:
        for title, query in EXPLORATION_QUERIES.items():
            print(f"\n--- {title} ---")
            rows = conn.execute(text(query)).fetchall()
            if not rows:
                print("No anomalies found.")
            for row in rows:
                print(dict(row._mapping))

if __name__ == "__main__":
    run_exploration()
