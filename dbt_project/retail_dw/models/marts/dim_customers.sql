SELECT
    MD5(CAST(customer_id AS TEXT)) AS customer_sk,
    customer_id,
    full_name,
    email,
    phone,
    signup_date,
    is_active,
    created_at,
    updated_at
FROM {{ ref('stg_customers') }}
