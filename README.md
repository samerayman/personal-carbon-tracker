# Personal Carbon Tracker Dashboard

A self-hosted Metabase dashboard over PostgreSQL for tracking personal carbon emissions across three categories: **transport, energy, and food**. Built to practise the SQL patterns that power decision-oriented analytics — CTEs, multi-table joins, and window functions — using a domain I actually care about.

> The two-table activity × emission-factor pattern at the core of this project is the same shape industrial carbon accounting platforms (e.g. carbmee) use at scale.

## What it shows

Two dashboards in Metabase:

1. **Monthly Summary** — total monthly footprint over time, plus the category breakdown for the current month, plus the month-over-month change.
2. **Highest-Impact Reductions** — categories ranked by carbon impact for the most recent month, so you see where reducing actually moves the number.

Both dashboards are powered by the SQL in [`queries/`](queries/). The walkthrough is in [`docs/QUERIES.md`](docs/QUERIES.md).

### Monthly Summary

![Monthly Summary dashboard](docs/screenshots/monthly-summary.png)

### Highest-Impact Reductions

![Highest-Impact Reductions dashboard](docs/screenshots/highest-impact.png)

## Architecture in one diagram

```
+----------------------+         +---------------------------+
|  emissions           |         |  emission_factors         |
|  (one row per        |  JOIN   |  (kg CO2e per unit, by    |
|   activity logged)   |-------->|   category/subcat/unit)   |
+----------------------+         +---------------------------+
        |                                    ^
        |                                    |
        +-----------+   FK   +---------------+
                    |        |
                    v        v
                +--------------------------+
                |  monthly_rollup (view)   |
                |  joins + aggregates the  |
                |  two tables by month     |
                +--------------------------+
                            |
                            v
                 +-----------------------+
                 |  Metabase dashboards  |
                 +-----------------------+
```

Two tables, one foreign key, one view, two dashboards. Everything else is a SELECT.

Full architecture rationale, including why the two-table split matters, is in [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## Quick start

Requires Docker and `psql` (or any Postgres client).

```bash
cp .env.example .env

docker compose up -d                 # postgres on :5432, metabase on :3000

# load schema, emission factors, ~6 months of seed activity, and the rollup view
psql "$(grep DB_URL .env | cut -d= -f2)" -f db/schema.sql
psql "$(grep DB_URL .env | cut -d= -f2)" -f db/factors.sql
psql "$(grep DB_URL .env | cut -d= -f2)" -f db/seed.sql
psql "$(grep DB_URL .env | cut -d= -f2)" -f queries/views.sql
```

Open Metabase at <http://localhost:3000>, add a Postgres connection (host `postgres`, db `carbon`, user `carbon`, password from `.env`), then follow [`docs/METABASE_GUIDE.md`](docs/METABASE_GUIDE.md) to build the two dashboards.

Step-by-step setup (incl. Windows PowerShell variants) is in [`docs/SETUP.md`](docs/SETUP.md).

## SQL highlights

The [`queries/`](queries/) directory demonstrates each pattern the CV claims, one file per pattern:

| File | Pattern | Why it matters |
|------|---------|----------------|
| [`01_monthly_rollup.sql`](queries/01_monthly_rollup.sql) | CTE + JOIN | Readable multi-step rollup of activity × factor |
| [`02_category_share.sql`](queries/02_category_share.sql) | `SUM() OVER (PARTITION BY month)` | Each category's % of monthly total |
| [`03_highest_impact.sql`](queries/03_highest_impact.sql) | `RANK() OVER (...)` | The "where to cut first" view |
| [`04_three_month_moving_avg.sql`](queries/04_three_month_moving_avg.sql) | `AVG() OVER (ROWS BETWEEN ...)` | Trend smoothing |
| [`05_month_over_month_change.sql`](queries/05_month_over_month_change.sql) | `LAG()` | Compare this month to last |

Full annotated walkthrough in [`docs/QUERIES.md`](docs/QUERIES.md).

## Why the two-table split

If I stored kilograms of CO2e directly on each emission row, recomputing history when an emission factor changes (German grid intensity has dropped ~10 g/kWh per year as renewables grow) would require backfilling every row. With the factor in its own table, you change one row and every historical query recomputes correctly.

This is exactly the shape industrial carbon platforms use: activity data from suppliers × emission factors from regulatory databases.

## Project layout

```
personal-carbon-tracker/
├── README.md                  # you are here
├── LICENSE
├── docker-compose.yml         # postgres + metabase
├── .env.example               # copy to .env
├── db/
│   ├── schema.sql             # two tables + indexes
│   ├── factors.sql            # emission factors seed
│   └── seed.sql               # ~6 months of generated activity
├── scripts/
│   └── generate_seed.py       # regenerate seed.sql deterministically
├── queries/
│   ├── views.sql              # the monthly_rollup view (load once)
│   ├── 01_monthly_rollup.sql
│   ├── 02_category_share.sql
│   ├── 03_highest_impact.sql
│   ├── 04_three_month_moving_avg.sql
│   └── 05_month_over_month_change.sql
└── docs/
    ├── ARCHITECTURE.md
    ├── QUERIES.md
    ├── METABASE_GUIDE.md
    └── SETUP.md
```

## Limitations & honesty

- The seed data is **plausible but generated** — not a real personal log. It's deterministic so reviewers can reproduce the same numbers.
- Emission factors are approximations from commonly cited EU / German sources, not regulator-grade. They are good enough to demonstrate the pattern; not good enough for a real disclosure.
- This is a **learning project**: it shows that I understand the data model, the SQL patterns, and the BI tooling — not that I'm operating a measurement service.

## License

MIT. See [LICENSE](LICENSE).
