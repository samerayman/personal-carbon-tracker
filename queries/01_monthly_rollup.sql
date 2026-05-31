-- 01 — CTE-based monthly rollup
--
-- Demonstrates: CTE + multi-table JOIN.
-- Output:       one row per (month, category) with total kg CO2e.
--
-- This is the same computation as monthly_rollup (the view), written out
-- step-by-step so each stage is inspectable.

WITH joined AS (
    SELECT
        e.occurred_on,
        e.category,
        e.quantity * f.kg_co2e_per_unit AS kg_co2e
    FROM emissions e
    JOIN emission_factors f
      ON (f.category, f.subcategory, f.unit)
       = (e.category, e.subcategory, e.unit)
),
per_month AS (
    SELECT
        date_trunc('month', occurred_on)::date AS month,
        category,
        SUM(kg_co2e) AS kg_co2e
    FROM joined
    GROUP BY 1, 2
)
SELECT month, category, ROUND(kg_co2e, 2) AS kg_co2e
FROM per_month
ORDER BY month, category;
