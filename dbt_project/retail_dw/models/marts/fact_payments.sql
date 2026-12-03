{{
    config(
        materialized='table'
    )
}}

SELECT
    MD5(CAST(p.payment_id AS TEXT)) AS payment_sk,
    p.payment_id,
    p.order_id,
    dc.customer_sk,
    dd.date_sk AS paid_date_sk,
    p.payment_method,
    p.payment_status,
    p.amount,
    p.transaction_ref,
    p.paid_at,
    (p.payment_status = 'successful')::INT AS is_successful
FROM {{ ref('stg_payments') }} p
LEFT JOIN {{ ref('stg_orders') }} o
    ON p.order_id = o.order_id
LEFT JOIN {{ ref('dim_customers') }} dc
    ON o.customer_id = dc.customer_id
LEFT JOIN {{ ref('dim_date') }} dd
    ON CAST(p.paid_at AS DATE) = dd.full_date