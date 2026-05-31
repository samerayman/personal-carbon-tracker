-- 02 — Category share of monthly total
--
-- Demonstrates: window function SUM() OVER (PARTITION BY ...).
-- Output:       each (month, category) with its kg CO2e AND its share of the month.

SELECT
    month,
    category,
    kg_co2e,
    ROUND(
        100.0 * kg_co2e
        / SUM(kg_co2e) OVER (PARTITION BY month),
        1
    ) AS pct_of_month
FROM monthly_rollup
ORDER BY month, pct_of_month DESC;
