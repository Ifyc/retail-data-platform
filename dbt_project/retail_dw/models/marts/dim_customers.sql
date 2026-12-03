SELECT DISTINCT
    MD5(CAST(canonical_customer_id AS TEXT)) AS customer_sk,
    canonical_customer_id AS customer_id,
    FIRST_VALUE(full_name) OVER (PARTITION BY canonical_customer_id ORDER BY updated_at DESC) AS full_name,
    FIRST_VALUE(email) OVER (PARTITION BY canonical_customer_id ORDER BY updated_at DESC) AS email,
    FIRST_VALUE(phone) OVER (PARTITION BY canonical_customer_id ORDER BY updated_at DESC) AS phone,
    FIRST_VALUE(signup_date) OVER (PARTITION BY canonical_customer_id ORDER BY updated_at ASC) AS signup_date,
    FIRST_VALUE(is_active) OVER (PARTITION BY canonical_customer_id ORDER BY updated_at DESC) AS is_active
FROM {{ ref('stg_customers') }}
