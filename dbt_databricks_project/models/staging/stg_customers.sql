WITH source AS (
    SELECT * FROM {{ source('bronze', 'customers') }}
)

SELECT
    customer_id,
    name          AS customer_name,
    email         AS customer_email,
    UPPER(tier)   AS customer_tier,
    updated_at
FROM source
WHERE customer_id IS NOT NULL

