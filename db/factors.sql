-- Emission factors. Approximations from publicly cited EU / German sources.
-- Good enough for a learning project; NOT good enough for regulatory disclosure.

BEGIN;

TRUNCATE TABLE emission_factors RESTART IDENTITY CASCADE;

INSERT INTO emission_factors (category, subcategory, unit, kg_co2e_per_unit, source) VALUES
    -- Transport (kg CO2e per km of travel)
    ('transport', 'car_petrol',    'km',   0.1710, 'EEA passenger-car avg'),
    ('transport', 'car_diesel',    'km',   0.1640, 'EEA passenger-car avg'),
    ('transport', 'car_ev',        'km',   0.0530, 'EV on German grid mix'),
    ('transport', 'bus',           'km',   0.0970, 'Urban bus avg'),
    ('transport', 'train_ice',     'km',   0.0080, 'Deutsche Bahn ICE 100% green'),
    ('transport', 'train_regional','km',   0.0410, 'Regional rail avg'),
    ('transport', 'subway',        'km',   0.0280, 'Urban metro avg'),
    ('transport', 'bike',          'km',   0.0000, 'Muscle-powered'),
    ('transport', 'ebike',         'km',   0.0100, 'Electric assist'),
    ('transport', 'flight_short',  'km',   0.2550, 'Short-haul economy w/ RF'),
    ('transport', 'flight_long',   'km',   0.1500, 'Long-haul economy w/ RF'),

    -- Energy (kg CO2e per kWh consumed)
    ('energy',    'electricity_grid',   'kWh', 0.3800, 'German grid avg 2024'),
    ('energy',    'electricity_green',  'kWh', 0.0200, 'Certified green tariff'),
    ('energy',    'natural_gas_heating','kWh', 0.2020, 'Natural gas combustion'),
    ('energy',    'district_heating',   'kWh', 0.2500, 'German district heating avg'),

    -- Food (kg CO2e per meal portion; meal ~ a typical home-cooked main)
    ('food',      'beef',         'meal', 7.0000, 'Beef-centred meal'),
    ('food',      'pork',         'meal', 1.8000, 'Pork-centred meal'),
    ('food',      'chicken',      'meal', 1.3000, 'Chicken-centred meal'),
    ('food',      'fish',         'meal', 1.0000, 'Fish-centred meal'),
    ('food',      'vegetarian',   'meal', 0.5000, 'Eggs / dairy / cheese meal'),
    ('food',      'vegan',        'meal', 0.3000, 'Plant-only meal'),
    ('food',      'dairy_milk',   'l',    1.4000, 'Per litre of cow milk'),
    ('food',      'coffee',       'cup',  0.0500, 'Per cup brewed');

COMMIT;
