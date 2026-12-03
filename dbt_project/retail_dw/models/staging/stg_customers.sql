WITH cleaned AS (
    SELECT
        customer_id,
        INITCAP(TRIM(first_name)) AS first_name,
        INITCAP(TRIM(last_name)) AS last_name,
        NULLIF(LOWER(TRIM(email)), '') AS email,
        NULLIF(TRIM(phone), '') AS phone,
        signup_date,
        is_active,
        created_at,
        updated_at,
        ROW_NUMBER() OVER (
            PARTITION BY NULLIF(LOWER(TRIM(email)), '')
            ORDER BY updated_at DESC, customer_id DESC
        ) AS rn
    FROM {{ source('raw_shop', 'customers') }}
)
SELECT
    customer_id,
    first_name,
    last_name,
    TRIM(CONCAT(first_name, ' ', last_name)) AS full_name,
    email,
    phone,
    signup_date,
    is_active,
    created_at,
    updated_at
FROM cleaned
WHERE email IS NULL OR rn = 1
