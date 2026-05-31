-- 05 — Month-over-month change per category
--
-- Demonstrates: window function LAG().
-- Output:       each (month, category) with its kg CO2e, the previous month's value,
--               and the absolute and percent change.

WITH with_prev AS (
    SELECT
        month,
        category,
        kg_co2e,
        LAG(kg_co2e) OVER (PARTITION BY category ORDER BY month) AS prev_kg_co2e
    FROM monthly_rollup
)
SELECT
    month,
    category,
    kg_co2e,
    prev_kg_co2e,
    ROUND(kg_co2e - prev_kg_co2e, 2) AS abs_change,
    CASE
        WHEN prev_kg_co2e IS NULL OR prev_kg_co2e = 0 THEN NULL
        ELSE ROUND(100.0 * (kg_co2e - prev_kg_co2e) / prev_kg_co2e, 1)
    END AS pct_change
FROM with_prev
ORDER BY category, month;
