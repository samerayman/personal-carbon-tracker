-- Personal Carbon Tracker — schema
--
-- Two tables: emissions (activity) and emission_factors (kg CO2e per unit).
-- A composite foreign key on (category, subcategory, unit) wires them together,
-- so every emission row is guaranteed to have a factor to multiply by.
--
-- Run once, then load db/factors.sql and db/seed.sql.

BEGIN;

DROP VIEW  IF EXISTS monthly_rollup;
DROP TABLE IF EXISTS emissions;
DROP TABLE IF EXISTS emission_factors;

CREATE TABLE emission_factors (
    category          TEXT          NOT NULL,
    subcategory       TEXT          NOT NULL,
    unit              TEXT          NOT NULL,
    kg_co2e_per_unit  NUMERIC(10,4) NOT NULL CHECK (kg_co2e_per_unit >= 0),
    source            TEXT,
    PRIMARY KEY (category, subcategory, unit)
);

COMMENT ON TABLE emission_factors IS 'kg CO2e per unit of activity, keyed by (category, subcategory, unit). Factors are approximations from publicly cited EU / German sources.';

CREATE TABLE emissions (
    id           SERIAL        PRIMARY KEY,
    occurred_on  DATE          NOT NULL,
    category     TEXT          NOT NULL,
    subcategory  TEXT          NOT NULL,
    quantity     NUMERIC(10,3) NOT NULL CHECK (quantity > 0),
    unit         TEXT          NOT NULL,
    note         TEXT,
    FOREIGN KEY (category, subcategory, unit)
        REFERENCES emission_factors (category, subcategory, unit)
);

COMMENT ON TABLE emissions IS 'One row per logged activity. The FK guarantees a matching factor exists.';

CREATE INDEX idx_emissions_occurred_on ON emissions (occurred_on);
CREATE INDEX idx_emissions_category    ON emissions (category);

COMMIT;
