-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Mergers of black holes and neutron stars heard on Earth since 2015, latest first:
-- masses in Suns and distance in billions of light years. Data from GWOSC (LIGO,
-- Virgo and KAGRA), CC BY 4.0.

-- The least probability that it is real, 0 to 1.
PARAM min_probability FLOAT DEFAULT 0.9;
-- How many events to answer.
PARAM n INT DEFAULT 30;

SELECT event, heard_at AS heard_at_utc, kind, mass_1_suns, mass_2_suns, final_mass_suns, distance_billion_ly, distance_low, distance_high, probability_real, signal_to_noise, catalog
FROM 's3://vent-data/serve/gravitational_waves.parquet'
WHERE coalesce(probability_real, 1) >= $min_probability
ORDER BY heard_at DESC
LIMIT $n;
