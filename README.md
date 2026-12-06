# Online Retail Data Platform (End-to-End ELT Pipeline)

This is an end-to-end data engineering capstone project. It extracts transactional retail data from a read-only PostgreSQL database (Supabase), loads it incrementally into a local PostgreSQL data warehouse (`retail_dw`), then transforms it into a tested Star Schema using **dbt**, and then it answers core business intelligence questions.

## The Architecture Overview Of The captone project

```text
Source DB (Supabase PostgreSQL, schema: shop)  [Read-Only]
       │
       │  Python ELT Pipeline (Chunked Reads, Retries, Watermarks)
       ▼
Warehouse: staging schema (Raw tables + etl_watermarks)
       │
       │  dbt Transformations (Staging Views -> Star Schema Marts + 28 Tests)
       ▼
Warehouse: analytics schema (Galaxy star schema :4 Dimensions + 2 Fact Tables)
       │
       ▼
SQL Business Analysis (5 Analytical Queries)
```

## The warehouse Data Model (Star Schema)

```mermaid
erDiagram
    DIM_CUSTOMERS ||--o{ FACT_ORDER_ITEMS : "places"
    DIM_PRODUCTS ||--o{ FACT_ORDER_ITEMS : "purchased in"
    DIM_ADDRESSES ||--o{ FACT_ORDER_ITEMS : "shipped to"
    DIM_DATE ||--o{ FACT_ORDER_ITEMS : "ordered on"
    DIM_CUSTOMERS ||--o{ FACT_PAYMENTS : "makes"
    DIM_DATE ||--o{ FACT_PAYMENTS : "paid on"

    FACT_ORDER_ITEMS {
        text order_item_sk PK
        bigint order_item_id UK
        bigint order_id
        text customer_sk FK
        text product_sk FK
        text shipping_address_sk FK
        int order_date_sk FK
        timestamp order_date
        text order_status
        int quantity
        numeric unit_price
        numeric discount_pct
        numeric gross_amount
        numeric discount_amount
        numeric net_revenue
        numeric cost_amount
    }

    FACT_PAYMENTS {
        text payment_sk PK
        bigint payment_id UK
        bigint order_id
        text customer_sk FK
        int payment_date_sk FK
        text payment_method
        text payment_status
        numeric amount
        text transaction_ref
    }

    DIM_CUSTOMERS {
        text customer_sk PK
        bigint customer_id UK
        text full_name
        text email
        text phone
        date signup_date
        boolean is_active
    }

    DIM_PRODUCTS {
        text product_sk PK
        bigint product_id UK
        text sku
        text product_name
        text category_name
        numeric unit_price
        numeric cost_price
        boolean is_active
    }

    DIM_ADDRESSES {
        text address_sk PK
        bigint address_id UK
        text address_type
        text city
        text state
        text region
        text country
        text postal_code
    }

    DIM_DATE {
        int date_sk PK
        date full_date
        int year
        int quarter
        int month
        text month_name
        int day_of_week
        boolean is_weekend
    }
```

### The modeling Decisions & Grain
* **Fact Grain:** One row in `fact_order_items` represents **a single line item within a customer order** (`order_item_id`), while one row in `fact_payments` represents **a single payment attempt** (`payment_id`).
* **Design Decisions:**
  1. Product categories were denormalized directly into `dim_products` to avoid snowflaking and simplify analytical queries.
  2. Duplicate customer emails in the source system are resolved to a canonical `customer_sk` in `stg_customers` and `dim_customers` so historical orders never become orphaned.

---

## The Ingestion Approach & Reliability (Python)
* **Why Python:** Chosen for fine-grained control over chunked streaming (`chunksize=10000` on `order_items`), custom retry logic, transactional watermarks, and structured logging.
* **Incremental Loading & Idempotency:** Lookup tables perform full refreshes, while large transactional tables (`orders`, `order_items`, `payments`) extract only records with `updated_at` greater than the stored watermark in `staging.etl_watermarks` and upsert using `INSERT ... ON CONFLICT DO UPDATE`.
* **Failure Handling & Recovery:** Database connections use a `@with_retry` decorator (3 attempts with wait backoff) and log all run metrics and errors to `logs/pipeline.log`. Because watermarks commit inside the same transaction as the data load, failed runs never advance the watermark and recover automatically on the next run without duplicates.

---

## Setup & How to Run

### 1. Clone & Configure Environment
```bash
git clone <your-repo-url>
cd retail-data-platform
python -m venv .venv
.venv\Scripts\activate        # Linux/Mac: source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env          # Fill in source and warehouse credentials
```

### 2. Initialize Warehouse Schemas
Run `sql/warehouse_ddl.sql` against your local `retail_dw` PostgreSQL database to create the `staging` and `analytics` schemas and raw staging tables.

### 3. Run Extract & Load Pipeline
```bash
python src/main.py
```

### 4. Run dbt Transformations, Seed & Tests
```bash
cd dbt_project/retail_dw
dbt seed
dbt run
dbt test
dbt docs generate
```

### 5. Run Business Intelligence Queries
Execute `sql/analysis_queries.sql` against the `analytics` schema in `retail_dw` to view answers to all 5 business questions.
