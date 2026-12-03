SELECT
    order_item_id,
    order_id,
    product_id,
    quantity,
    unit_price,
    COALESCE(discount_pct, 0) AS discount_pct,
    ROUND(quantity * unit_price, 2) AS gross_amount,
    ROUND(quantity * unit_price * (COALESCE(discount_pct, 0) / 100.0), 2) AS discount_amount,
    ROUND(quantity * unit_price * (1 - COALESCE(discount_pct, 0) / 100.0), 2) AS net_revenue,
    created_at,
    updated_at
FROM {{ source('raw_shop', 'order_items') }}
WHERE quantity > 0
  AND unit_price > 0
