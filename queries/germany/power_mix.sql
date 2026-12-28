-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Where the power in Germany's public network comes from, by month or year since
-- 2015: terawatt-hours made by each source and used, and the share of renewables in
-- what is made. What homes and factories make and use themselves is not in it. Data
-- from the Bundesnetzagentur (SMARD.de, CC BY 4.0).

-- month or year.
PARAM by STRING DEFAULT 'year';
-- How many periods to answer, newest first.
PARAM n INT DEFAULT 12;

WITH h AS (
  SELECT *, from_utc_timestamp(time_utc, 'Europe/Berlin') AS t, COALESCE(solar_mw, 0) + COALESCE(onshore_wind_mw, 0) + COALESCE(offshore_wind_mw, 0) + COALESCE(biomass_mw, 0) + COALESCE(hydro_mw, 0) + COALESCE(other_renewable_mw, 0) AS renewable,
         COALESCE(brown_coal_mw, 0) + COALESCE(hard_coal_mw, 0) + COALESCE(gas_mw, 0) + COALESCE(other_fossil_mw, 0) + COALESCE(nuclear_mw, 0) AS rest
  FROM 's3://vent-data/serve/germany_power.parquet' WHERE solar_mw IS NOT NULL AND onshore_wind_mw IS NOT NULL
),
p AS (SELECT CASE WHEN lower($by) = 'month' THEN make_date(year(t), month(t), 1) ELSE make_date(year(t), 1, 1) END AS period, * FROM h)
SELECT period, count(*) AS hours, sum(used_mw) / 1000000 AS used_twh, sum(solar_mw) / 1000000 AS solar_twh, sum(onshore_wind_mw) / 1000000 AS onshore_wind_twh, sum(offshore_wind_mw) / 1000000 AS offshore_wind_twh, sum(biomass_mw) / 1000000 AS biomass_twh,
       sum(hydro_mw) / 1000000 AS hydro_twh, sum(brown_coal_mw) / 1000000 AS brown_coal_twh, sum(hard_coal_mw) / 1000000 AS hard_coal_twh, sum(gas_mw) / 1000000 AS gas_twh, sum(nuclear_mw) / 1000000 AS nuclear_twh, sum(renewable) * 100 / sum(renewable + rest) AS renewable_pct
FROM p
GROUP BY period
ORDER BY period DESC
LIMIT $n;
