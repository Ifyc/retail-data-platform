{{
    config(
        materialized='incremental',
        unique_key='order_item_id'
    )
}}

SELECT
    MD5(CAST(oi.order_item_id AS TEXT)) AS order_item_sk,
    oi.order_item_id,
    oi.order_id,
    dc.customer_sk,
    dp.product_sk,
    da.address_sk AS shipping_address_sk,
    dd.date_sk AS order_date_sk,
    o.order_date,
    o.order_status,
    oi.quantity,
    oi.unit_price,
    oi.discount_pct,
    oi.gross_amount,
    oi.discount_amount,
    oi.net_revenue,
    ROUND(oi.quantity * COALESCE(dp.cost_price, 0), 2) AS cost_amount,
    GREATEST(oi.updated_at, o.updated_at) AS updated_at
FROM {{ ref('stg_order_items') }} oi
INNER JOIN {{ ref('stg_orders') }} o
    ON oi.order_id = o.order_id
LEFT JOIN {{ ref('stg_customers') }} sc
    ON o.customer_id = sc.customer_id
LEFT JOIN {{ ref('dim_customers') }} dc
    ON sc.canonical_customer_id = dc.customer_id
LEFT JOIN {{ ref('dim_products') }} dp
    ON oi.product_id = dp.product_id
LEFT JOIN {{ ref('dim_addresses') }} da
    ON o.shipping_address_id = da.address_id
LEFT JOIN {{ ref('dim_date') }} dd
    ON CAST(o.order_date AS DATE) = dd.full_date

{% if is_incremental() %}
WHERE GREATEST(oi.updated_at, o.updated_at) > (SELECT MAX(updated_at) FROM {{ this }})
{% endif %}
