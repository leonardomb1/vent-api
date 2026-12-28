-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What makes Germany's power in the latest hours that every source has reported:
-- megawatts by source, what the public network uses and the share of renewables.
-- Wind and sun come some hours late, a day or two around holidays. German time.
-- Data from the Bundesnetzagentur (SMARD.de, CC BY 4.0).

-- How many hours to answer, newest first.
PARAM n INT DEFAULT 24;

SELECT from_utc_timestamp(time_utc, 'Europe/Berlin') AS hour, used_mw, solar_mw, onshore_wind_mw, offshore_wind_mw, biomass_mw, hydro_mw, brown_coal_mw, hard_coal_mw, gas_mw, pumped_storage_mw,
       (COALESCE(solar_mw, 0) + COALESCE(onshore_wind_mw, 0) + COALESCE(offshore_wind_mw, 0) + COALESCE(biomass_mw, 0) + COALESCE(hydro_mw, 0) + COALESCE(other_renewable_mw, 0)) * 100
         / NULLIF(COALESCE(solar_mw, 0) + COALESCE(onshore_wind_mw, 0) + COALESCE(offshore_wind_mw, 0) + COALESCE(biomass_mw, 0) + COALESCE(hydro_mw, 0) + COALESCE(other_renewable_mw, 0) + COALESCE(brown_coal_mw, 0) + COALESCE(hard_coal_mw, 0) + COALESCE(gas_mw, 0) + COALESCE(other_fossil_mw, 0), 0) AS renewable_pct
FROM 's3://vent-data/serve/germany_power.parquet'
WHERE time_utc >= now() - INTERVAL 14 DAY AND solar_mw IS NOT NULL AND onshore_wind_mw IS NOT NULL
ORDER BY time_utc DESC
LIMIT $n;
