WITH date_spine AS (
    SELECT GENERATE_SERIES(
        '2020-01-01'::DATE,
        '2030-12-31'::DATE,
        '1 day'::INTERVAL
    )::DATE AS full_date
)
SELECT
    TO_CHAR(full_date, 'YYYYMMDD')::INT AS date_sk,
    full_date,
    EXTRACT(YEAR FROM full_date)::INT AS year,
    EXTRACT(QUARTER FROM full_date)::INT AS quarter,
    EXTRACT(MONTH FROM full_date)::INT AS month,
    TRIM(TO_CHAR(full_date, 'Month')) AS month_name,
    EXTRACT(DOW FROM full_date)::INT AS day_of_week,
    CASE WHEN EXTRACT(DOW FROM full_date) IN (0, 6) THEN TRUE ELSE FALSE END AS is_weekend
FROM date_spine
