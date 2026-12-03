# Warehouse Star Schema ERD

## Entity Relationship Diagram

```mermaid
erDiagram
    DIM_CUSTOMERS ||--o{ FACT_ORDER_ITEMS : "places"
    DIM_PRODUCTS ||--o{ FACT_ORDER_ITEMS : "purchased in"
    DIM_ADDRESSES ||--o{ FACT_ORDER_ITEMS : "shipped to"
    DIM_DATE ||--o{ FACT_ORDER_ITEMS : "ordered on"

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

## Design Notes
* **Fact Table Grain:** One row in `fact_order_items` represents **a single line item within a customer order** (`order_item_id`). Modeling at the line-item grain enables accurate aggregation of revenue, discounts, and gross profit across products, categories, customers, regions, and dates.
* **Denormalized Product Dimension:** Product categories (`category_name`, `category_description`) are denormalized directly into `dim_products` to eliminate snowflaking and simplify downstream analytical joins.
