
WITH ordered_dates AS (

    SELECT
        full_date,

        LAG(full_date) OVER (
            ORDER BY full_date
        ) AS previous_date

    FROM {{ ref('dim_date') }}

)

SELECT
    full_date,
    previous_date

FROM ordered_dates

WHERE previous_date IS NOT NULL
  AND full_date <> previous_date + 1
