SELECT
    MD5(CAST(a.address_id AS TEXT)) AS address_sk,
    a.address_id,
    a.customer_id,
    a.address_type,
    a.address_line,
    a.city,
    a.state,
    COALESCE(r.region, 'Other') AS region,
    a.country,
    a.postal_code,
    a.is_default
FROM {{ ref('stg_addresses') }} a
LEFT JOIN {{ ref('state_regions') }} r
    ON LOWER(TRIM(a.state)) = LOWER(TRIM(r.state))
