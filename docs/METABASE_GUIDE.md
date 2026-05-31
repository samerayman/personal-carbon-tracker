# Metabase dashboard guide

How to recreate the two dashboards in the Metabase UI.

Each chart is a saved Question (SQL); each dashboard is a layout of those Questions. The SQL is already in [`../queries/`](../queries/) — you can copy/paste it into Metabase's native SQL editor.

---

## Dashboard 1 — Monthly Summary

Big-picture view of "how am I trending?"

### Question 1.1 — Total monthly kg CO2e (line chart)

**SQL** (paste into Metabase's SQL editor; database = `carbon`):

```sql
SELECT month, SUM(kg_co2e) AS total_kg_co2e
FROM monthly_rollup
GROUP BY month
ORDER BY month;
```

**Visualization**: Line chart. X = `month`. Y = `total_kg_co2e`.
**Save as**: `Monthly total CO2e`.

### Question 1.2 — Stacked category breakdown (bar chart)

```sql
SELECT month, category, kg_co2e
FROM monthly_rollup
ORDER BY month, category;
```

**Visualization**: Bar chart, stacked. X = `month`. Y = `kg_co2e`. Series = `category`.
**Save as**: `Monthly breakdown by category`.

### Question 1.3 — This month vs last month (table)

```sql
SELECT category, kg_co2e AS this_month, prev_kg_co2e AS last_month, pct_change AS pct_change
FROM (
    SELECT
        month, category, kg_co2e,
        LAG(kg_co2e) OVER (PARTITION BY category ORDER BY month) AS prev_kg_co2e,
        CASE
            WHEN LAG(kg_co2e) OVER (PARTITION BY category ORDER BY month) IS NULL
                OR LAG(kg_co2e) OVER (PARTITION BY category ORDER BY month) = 0
                THEN NULL
            ELSE ROUND(
                100.0 * (kg_co2e - LAG(kg_co2e) OVER (PARTITION BY category ORDER BY month))
                / LAG(kg_co2e) OVER (PARTITION BY category ORDER BY month),
                1
            )
        END AS pct_change
    FROM monthly_rollup
) t
WHERE month = (SELECT MAX(month) FROM monthly_rollup);
```

**Visualization**: Table. (Add conditional formatting on `pct_change`: green for negative, red for positive.)
**Save as**: `MoM change — current month`.

### Layout

Create a new Dashboard called **Monthly Summary**. Drag the three Questions in. Suggested layout:

```
+----------------------------------------+
|  Monthly total CO2e (line)             |   full width
+----------------------------------------+
|  Monthly breakdown by category (bar)   |   full width
+----------------------------------------+
|  MoM change — current month (table)    |   full width
+----------------------------------------+
```

---

## Dashboard 2 — Highest-Impact Reductions

The decision view: "where do I cut first?"

### Question 2.1 — Latest-month ranking (bar chart)

```sql
SELECT category, kg_co2e, impact_rank
FROM (
    SELECT
        month, category, kg_co2e,
        RANK() OVER (PARTITION BY month ORDER BY kg_co2e DESC) AS impact_rank
    FROM monthly_rollup
) ranked
WHERE month = (SELECT MAX(month) FROM monthly_rollup)
ORDER BY impact_rank;
```

**Visualization**: Bar chart, horizontal. X = `kg_co2e`. Y = `category` (sorted by rank).
**Save as**: `Latest month — categories by impact`.

### Question 2.2 — Trend with 3-month moving average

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

**Visualization**: Line chart. X = `month`. Y = `kg_co2e_3mo_avg`. Series = `category`.
**Save as**: `3-month trend by category`.

### Layout

New Dashboard called **Highest-Impact Reductions**:

```
+----------------------------------------+
|  Latest month — by impact (h-bar)      |   full width
+----------------------------------------+
|  3-month trend by category (line)      |   full width
+----------------------------------------+
```

---

## Screenshots

Once the dashboards render, capture two screenshots and drop them in `docs/screenshots/`:

- `monthly-summary.png`
- `highest-impact.png`

Add them to the top of the main README so reviewers see the output without spinning up the stack.

---

## Why this layout

- **Two dashboards, not one.** Each one answers a single question. The Monthly Summary answers *what's happening*; the Highest-Impact view answers *what should I do about it*.
- **Trend on top of the impact view**, not the summary view. The summary is for status; the impact view is for decisions, and decisions need history.
- **No raw-table charts.** Every Question reads from the `monthly_rollup` view. If the underlying schema changes, you update the view definition and the dashboards keep working.
