SELECT
    MD5(CAST(p.product_id AS TEXT)) AS product_sk,
    p.product_id,
    p.sku,
    p.product_name,
    COALESCE(c.category_name, 'Uncategorized') AS category_name,
    c.description AS category_description,
    p.unit_price,
    p.cost_price,
    p.is_active,
    p.created_at,
    p.updated_at
FROM {{ ref('stg_products') }} p
LEFT JOIN {{ ref('stg_categories') }} c
    ON p.category_id = c.category_id
