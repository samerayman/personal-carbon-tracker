-- 04 — Three-month moving average per category
--
-- Demonstrates: window function AVG() OVER (PARTITION BY ... ROWS BETWEEN ...).
-- Output:       each (month, category) plus a smoothed 3-month trailing average.

SELECT
    month,
    category,
    kg_co2e,
    ROUND(
        AVG(kg_co2e) OVER (
            PARTITION BY category
            ORDER BY month
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ),
        2
    ) AS kg_co2e_3mo_avg
FROM monthly_rollup
ORDER BY category, month;
