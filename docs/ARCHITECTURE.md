# Architecture

## The shape

Two tables, one foreign key, one view, two dashboards.

```
emissions  ─[ FK on (category, subcategory, unit) ]─>  emission_factors
                              │
                              ▼
                       monthly_rollup (view)
                              │
                              ▼
                      Metabase dashboards
```

## Why two tables — the design call

Every emission line is **activity × factor**. There are two ways to store the result:

| Option | What you store | Trade-off |
|--------|----------------|-----------|
| One table | quantity + unit + a precomputed kg_co2e column on every row | Fast to query — but every time an emission factor changes (the German grid mix has been dropping ~10 g CO2e/kWh per year as renewables grow), you have to backfill every historical row that used it. |
| Two tables (this repo) | quantity + unit on `emissions`; the factor lives in `emission_factors` | Slower to query by a hair (one JOIN) — but updating a factor is changing one row, and every historical query recomputes correctly. |

The two-table split is the right call for any dataset where the conversion factor is the thing most likely to change. This is the same shape industrial carbon accounting platforms use: activity data from suppliers × factors from regulatory databases (DEFRA, EPA, IPCC).

## The foreign key

The FK on `emissions(category, subcategory, unit)` → `emission_factors(category, subcategory, unit)` makes it **impossible to log an emission whose factor isn't defined**. That's a database-level guarantee — no application code needed.

If you want to add a new activity type (say, e-scooter rides), you add the row to `emission_factors` first; then the FK lets you log activity against it. That ordering is intentional.

## The view (`monthly_rollup`)

The view computes monthly kg CO2e per category:

```sql
SELECT
    date_trunc('month', e.occurred_on)::date AS month,
    e.category,
    ROUND(SUM(e.quantity * f.kg_co2e_per_unit), 2) AS kg_co2e
FROM emissions e
JOIN emission_factors f
  ON (f.category, f.subcategory, f.unit)
   = (e.category, e.subcategory, e.unit)
GROUP BY 1, 2;
```

Every dashboard query reads from this view, not from the raw tables. That gives you one stable contract — `(month, category, kg_co2e)` — that the dashboards depend on. If the underlying tables change shape, you fix the view and the dashboards keep working.

This is a small instance of a real analytics-engineering pattern: **the BI layer should not read raw tables**.

## Why Metabase

- Free, self-hosted, open-source.
- Reads Postgres natively, including views.
- The dashboard model is "Questions" (saved queries) + "Dashboards" (collections of Questions), which maps cleanly onto SQL files in a repo.
- It's the BI tool carbmee uses, so practising on it is directly transferable.

## What the dashboards back

| Dashboard | Question | Backed by |
|-----------|----------|-----------|
| Monthly Summary | "How is my footprint trending?" | `01_monthly_rollup.sql` + `02_category_share.sql` + `05_month_over_month_change.sql` |
| Highest-Impact Reductions | "Where do I cut first?" | `03_highest_impact.sql` (filtered to latest month) + `04_three_month_moving_avg.sql` |

## Limitations of this design

- **No user / household dimension.** Single-user. If you wanted to share an account with someone, you'd add a `users` table and a `user_id` column.
- **No time-of-day granularity.** A daily-level grain is plenty for personal tracking; carbmee would obviously go finer for industrial activity data.
- **Factors are static.** A real system would version factors and join on the factor that was valid at the time of activity. Out of scope for a learning project — but the two-table split is what makes that possible without rewriting anything.
