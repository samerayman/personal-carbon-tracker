# Setup guide

A step-by-step walkthrough. The quick version is in the README; this one covers Windows / PowerShell and troubleshooting.

## Prerequisites

- Docker Desktop (running)
- A Postgres client. Any of:
  - `psql` (comes with Postgres or `brew install libpq` on macOS)
  - DBeaver / TablePlus / pgAdmin
  - The `psql` shipped inside the running container (`docker exec carbon-postgres psql ...`)

## 1. Configure

```bash
cp .env.example .env
# Edit POSTGRES_PASSWORD in .env if you want something other than the default.
```

## 2. Bring up Postgres + Metabase

```bash
docker compose up -d
```

That starts two containers:

- `carbon-postgres` on `localhost:5432`
- `carbon-metabase` on `localhost:3000`

`docker compose ps` should show both as `running` (Postgres `healthy`).

## 3. Load schema, factors, seed activity, and the view

### macOS / Linux

```bash
export DB_URL=postgresql://carbon:carbon@localhost:5432/carbon
psql "$DB_URL" -f db/schema.sql
psql "$DB_URL" -f db/factors.sql
psql "$DB_URL" -f db/seed.sql
psql "$DB_URL" -f queries/views.sql
```

### Windows PowerShell

```powershell
$env:DB_URL = "postgresql://carbon:carbon@localhost:5432/carbon"
psql $env:DB_URL -f db/schema.sql
psql $env:DB_URL -f db/factors.sql
psql $env:DB_URL -f db/seed.sql
psql $env:DB_URL -f queries/views.sql
```

### No psql installed? Use the one inside the container

```bash
docker exec -i carbon-postgres psql -U carbon -d carbon < db/schema.sql
docker exec -i carbon-postgres psql -U carbon -d carbon < db/factors.sql
docker exec -i carbon-postgres psql -U carbon -d carbon < db/seed.sql
docker exec -i carbon-postgres psql -U carbon -d carbon < queries/views.sql
```

## 4. Sanity-check the data

```bash
psql "$DB_URL" -c "SELECT COUNT(*) AS rows FROM emissions;"
psql "$DB_URL" -c "SELECT * FROM monthly_rollup ORDER BY month, category LIMIT 12;"
```

Expect roughly **1,100+ emission rows** and **18 rows in `monthly_rollup`** (six months × three categories).

## 5. Connect Metabase to Postgres

Open <http://localhost:3000>.

1. Set up your Metabase admin user (first-time only).
2. Choose **PostgreSQL** when prompted to add a database.
3. Settings (these match `.env.example`):
   - **Host**: `postgres` (the container name on the docker-compose network) — NOT `localhost`
   - **Port**: `5432`
   - **Database name**: `carbon`
   - **Username**: `carbon`
   - **Password**: whatever you set in `.env`
4. Save. Metabase scans the schema; you should see `emissions`, `emission_factors`, and the `monthly_rollup` view.

## 6. Build the dashboards

See [METABASE_GUIDE.md](METABASE_GUIDE.md).

## Re-seeding

To regenerate the activity data (seed is deterministic):

```bash
python scripts/generate_seed.py
docker exec -i carbon-postgres psql -U carbon -d carbon < db/seed.sql
```

## Tearing it all down

```bash
docker compose down -v   # -v wipes the volumes (start fresh next time)
```

## Troubleshooting

- **`docker compose up -d` exits with port 5432 already in use** — you have a local Postgres on the same port. Change the host-side mapping in `docker-compose.yml` (e.g. `"5433:5432"`) and update `DB_URL`.
- **Metabase can't see the Postgres tables** — host must be `postgres` (the container name on the Docker network), not `localhost`.
- **`COUNT(*)` returns 0** — the `db/seed.sql` step didn't run. Re-run it; check for an error from the FK constraint (factors must be loaded first).
