-- monthly_rollup: the one view every dashboard query reads from.
-- Encapsulates the activity x factor JOIN and the date_trunc.

CREATE OR REPLACE VIEW monthly_rollup AS
SELECT
    date_trunc('month', e.occurred_on)::date AS month,
    e.category,
    ROUND(SUM(e.quantity * f.kg_co2e_per_unit), 2) AS kg_co2e
FROM emissions e
JOIN emission_factors f
  ON (f.category, f.subcategory, f.unit)
   = (e.category, e.subcategory, e.unit)
GROUP BY 1, 2
ORDER BY 1, 2;

COMMENT ON VIEW monthly_rollup IS
    'Monthly kg CO2e per category. The dashboards depend on this stable shape.';
