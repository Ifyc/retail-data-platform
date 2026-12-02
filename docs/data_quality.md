# Source Data Quality Report & Cleaning Strategy

## 1. Executive Summary
Before building the warehouse transformations, all 7 source tables in the read-only `shop` schema were audited for missing values, duplicate records, inconsistent text formatting, and invalid numeric figures. All identified anomalies are preserved in the raw `staging` layer and systematically cleaned in the **dbt staging models (`stg_*`)**.

## 2. Summary of Source Tables Audited

| Source Table | Total Rows | Primary Key | Key Observations |
| :--- | :---: | :--- | :--- |
| `shop.categories` | 8 | `category_id` | Clean lookup table; denormalized into `dim_products`. |
| `shop.customers` | 310 | `customer_id` | Duplicate email addresses and missing emails/phone numbers. |
| `shop.addresses` | 465 | `address_id` | All records located in `Nigeria`; text casing/whitespace standardized. |
| `shop.products` | 48 | `product_id` | No negative prices, zero prices, or cost > unit price anomalies. |
| `shop.orders` | 1,500 | `order_id` | Status strings require lowercase/trim standardization. |
| `shop.order_items` | 3,651 | `order_item_id` | Contains 5 line items with invalid quantities (`<= 0`). |
| `shop.payments` | 1,583 | `payment_id` | Standardized lowercase methods and statuses (`successful`, `failed`, `pending`, `refunded`). |

## 3. Detailed Findings & Transformation Rules

### A. Duplicate Customer Records (`shop.customers`)
* **Finding:** Multiple customer accounts share identical email addresses (appearing 2 times each, e.g., `funke.lawal37@example.com`, `sade.adeleke36@example.com`, `halima.okonkwo39@example.com`, `tunde.eze33@example.com`), alongside 15 records with `NULL` emails.
* **Impact:** Joins on customer email or uncleaned customer tables would inflate customer counts and split customer lifetime value (LTV).
* **Cleaning Rule (`stg_customers`):** Normalize email strings with `LOWER(TRIM(email))` and deduplicate non-null emails using a window function (`ROW_NUMBER() OVER (PARTITION BY LOWER(TRIM(email)) ORDER BY updated_at DESC)`) to retain the most recent record.

### B. Missing Contact Details (`shop.customers`)
* **Finding:** Out of 310 customer rows, **15 records** are missing an `email` (`NULL` or blank) and **12 records** are missing a `phone` number (`0` missing names).
* **Impact:** Blank strings (`''`) vs. `NULL` values cause inconsistent filtering in downstream BI tools.
* **Cleaning Rule (`stg_customers`):** Convert empty/whitespace-only strings to true SQL `NULL`s using `NULLIF(TRIM(email), '')` and `NULLIF(TRIM(phone), '')`.

### C. Invalid Line-Item Quantities (`shop.order_items`)
* **Finding:** **5 rows** in `shop.order_items` contain `quantity <= 0` (`0` rows had invalid `unit_price <= 0` or out-of-bounds `discount_pct`).
* **Impact:** Including zero or negative quantities distorts total units sold and net revenue metrics in `fact_order_items`.
* **Cleaning Rule (`stg_order_items`):** Filter out invalid records using `WHERE quantity > 0 AND unit_price > 0`.

### D. Text Standardization (`shop.orders`, `shop.payments`, `shop.addresses`)
* **Finding:** 
  * `shop.payments` contains 5 payment methods (`bank_transfer`, `card`, `pay_on_delivery`, `ussd`, `wallet`) and 4 statuses (`successful`, `failed`, `pending`, `refunded`).
  * `shop.addresses` contains 465 records all scoped to `Nigeria`.
* **Cleaning Rule (`stg_orders`, `stg_payments`, `stg_addresses`):** Apply `LOWER(TRIM(...))` on status and payment method fields, and `INITCAP(TRIM(...))` on `city`, `state`, and `country` fields to prevent grouping fragmentation from leading/trailing spaces or mixed casing.
