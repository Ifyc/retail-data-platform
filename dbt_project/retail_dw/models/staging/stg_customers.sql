WITH standardized AS (
    SELECT
        customer_id,
        INITCAP(TRIM(first_name)) AS first_name,
        INITCAP(TRIM(last_name)) AS last_name,
        NULLIF(LOWER(TRIM(email)), '') AS email,
        NULLIF(TRIM(phone), '') AS phone,
        signup_date,
        is_active,
        created_at,
        updated_at
    FROM {{ source('raw_shop', 'customers') }}
)
SELECT
    customer_id,
    CASE
        WHEN email IS NOT NULL THEN FIRST_VALUE(customer_id) OVER (
            PARTITION BY email ORDER BY updated_at DESC, customer_id DESC
        )
        ELSE customer_id
    END AS canonical_customer_id,
    first_name,
    last_name,
    TRIM(CONCAT(first_name, ' ', last_name)) AS full_name,
    email,
    phone,
    signup_date,
    is_active,
    created_at,
    updated_at
FROM standardized
