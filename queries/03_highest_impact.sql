-- 03 — Highest-impact categories per month
--
-- Demonstrates: window function RANK() OVER (PARTITION BY ... ORDER BY ...).
-- Output:       categories ranked by kg CO2e within each month, biggest first.
--
-- This backs the "Highest-Impact Reductions" dashboard:
-- to filter to the latest month only, add: WHERE month = (SELECT MAX(month) FROM monthly_rollup)

SELECT
    month,
    category,
    kg_co2e,
    RANK() OVER (PARTITION BY month ORDER BY kg_co2e DESC) AS impact_rank
FROM monthly_rollup
ORDER BY month DESC, impact_rank;
