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

## dbt Data Lineage Graph

![dbt Lineage Graph](docs/lineage_graph.png)

---

## Ingestion Approach & Reliability (Python)

* **Why I Chose Python:** I built the ingestion pipeline in Python so I could have full control over reading large tables in chunks (`chunksize=10000` for `order_items`), handling retries, tracking watermarks, and logging each run cleanly.
* **Incremental Loading & Idempotency:** For smaller lookup tables, my pipeline runs a full refresh. For larger transactional tables (`orders`, `order_items`, and `payments`), it checks `staging.etl_watermarks` to pull only rows where `updated_at` is newer than the last run, then upserts them using `INSERT ... ON CONFLICT DO UPDATE` so re-running the script never creates duplicates.
* **Failure Handling & Recovery:** I wrapped database connections in a `@with_retry` decorator (up to 3 attempts with a short wait between retries) and configured structured logging to save every run status and error to `logs/pipeline.log`. Because each watermark updates inside the same database transaction as the data load, a failed run leaves the watermark untouched and picks up right where it left off on the next run.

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

---

## Key Business Intelligence Insights (`sql/analysis_queries.sql`)

| # | Business Question | Key Finding |
| :--- | :--- | :--- |
| **1** | **Monthly Revenue & MoM Growth** | Monthly revenue grew steadily from **₦319,675.00** to a peak of **₦9,687,555.00** (with a **+1,022.51%** jump after the initial launch month), before tapering in the final partial month. |
| **2** | **Top 5 Products per Category** | **Electronics** leads all categories in top-product sales, anchored by **Smart Watch** (**₦4,784,500.00**), followed by **Blender** in Home & Kitchen (**₦3,488,800.00**) and **Canvas Sneakers** in Fashion (**₦2,628,150.00**). |
| **3** | **Customer Lifetime Value & Tiers** | Active buyers are segmented evenly into **Gold**, **Silver**, and **Bronze** tiers via `NTILE(3)`, with Gold-tier repeat buyers driving the majority of store revenue. |
| **4** | **Payment Success Rate by Method** | Across all five payment methods, **Payment on Delivery** achieved the highest reliability with a **79.55%** success rate. |
| **5** | **New vs. Returning Customers** | Early months were driven by new customer acquisition (peaking at **54 new buyers** in February), until **returning customers overtook new buyers in April** (`39` vs. `36`) and peaked at **100 returning buyers** in October. |
