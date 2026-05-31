# Query walkthrough

Each query lives in [`../queries/`](../queries/) as a single `.sql` file and demonstrates one analytical pattern. They all read from the `monthly_rollup` view (defined in `views.sql`).

## 01 — Monthly rollup (CTE + JOIN)

[`01_monthly_rollup.sql`](../queries/01_monthly_rollup.sql)

```sql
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
```

**Why two CTEs instead of one query**: the `joined` step is the activity-times-factor multiplication; the `per_month` step is the time bucket and aggregation. Splitting them makes each step inspectable in isolation — useful when an unexpected number appears and you want to see whether the JOIN is wrong, the factor is wrong, or the aggregation is wrong.

## 02 — Each category's share of the month (window function: SUM OVER)

[`02_category_share.sql`](../queries/02_category_share.sql)

```sql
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
```

`SUM() OVER (PARTITION BY month)` computes the month's grand total **alongside each row** without collapsing the data. The output keeps one row per (month, category) but each row knows its share of the month.

If you did this with a self-join + GROUP BY, the SQL would be twice as long and read worse.

## 03 — Highest-impact ranking per month (window function: RANK OVER)

[`03_highest_impact.sql`](../queries/03_highest_impact.sql)

```sql
SELECT
    month,
    category,
    kg_co2e,
    RANK() OVER (PARTITION BY month ORDER BY kg_co2e DESC) AS impact_rank
FROM monthly_rollup
ORDER BY month DESC, impact_rank;
```

`RANK() OVER (PARTITION BY month ORDER BY kg_co2e DESC)` assigns 1 to the biggest category that month, 2 to the next, and so on — independently inside each month.

**Why this matters for the dashboard**: the whole point of the "Highest-Impact Reductions" view is "where do I cut first?" The rank does that directly. To get just the current month for the dashboard tile, add:

```sql
WHERE month = (SELECT MAX(month) FROM monthly_rollup)
```

## 04 — Three-month moving average (window function: AVG OVER ROWS BETWEEN)

[`04_three_month_moving_avg.sql`](../queries/04_three_month_moving_avg.sql)

```sql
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
```

The `ROWS BETWEEN 2 PRECEDING AND CURRENT ROW` is the window. For each row, the average covers the current month plus the previous two — a trailing 3-month smoothing.

**Why moving average**: monthly numbers bounce around (one flight, one cold week of heating). The 3-month line is the underlying trend you actually want to react to.

## 05 — Month-over-month change (window function: LAG)

[`05_month_over_month_change.sql`](../queries/05_month_over_month_change.sql)

```sql
WITH with_prev AS (
    SELECT
        month,
        category,
        kg_co2e,
        LAG(kg_co2e) OVER (PARTITION BY category ORDER BY month) AS prev_kg_co2e
    FROM monthly_rollup
)
SELECT
    month, category, kg_co2e, prev_kg_co2e,
    ROUND(kg_co2e - prev_kg_co2e, 2) AS abs_change,
    CASE
        WHEN prev_kg_co2e IS NULL OR prev_kg_co2e = 0 THEN NULL
        ELSE ROUND(100.0 * (kg_co2e - prev_kg_co2e) / prev_kg_co2e, 1)
    END AS pct_change
FROM with_prev
ORDER BY category, month;
```

`LAG(kg_co2e) OVER (PARTITION BY category ORDER BY month)` pulls last month's value alongside this month's, per category.

**The CASE**: division by zero or NULL has to be handled explicitly — for the first row in each partition `prev_kg_co2e` is NULL.

## Pattern coverage summary

| SQL feature | Demonstrated in |
|-------------|-----------------|
| CTE (`WITH ... AS`) | 01, 05 |
| `JOIN` across two tables (composite key) | 01 (explicit), all others (via the view) |
| `GROUP BY` aggregation | 01 |
| `SUM() OVER (PARTITION BY ...)` | 02 |
| `RANK() OVER (PARTITION BY ... ORDER BY ...)` | 03 |
| `AVG() OVER (... ROWS BETWEEN ...)` | 04 |
| `LAG()` | 05 |
| `CASE` for safe division | 05 |
| Subquery in `WHERE` | (dashboard variant of 03) |

## Verification

Every `.sql` file in this repo parses cleanly as PostgreSQL dialect via `sqlglot`. Run end-to-end on `postgres:16` via the docker-compose stack to confirm semantics.
