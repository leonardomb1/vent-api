-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Where France's power comes from, by month or year since 2012: terawatt-hours made
-- by each source, used, and sold abroad (net imports are negative when France
-- sells), and the CO2 of a kWh. The period under way counts the days it has. Data
-- from RTE (éCO2mix, Licence Ouverte).

-- month or year.
PARAM by STRING DEFAULT 'year';
-- How many periods to answer, newest first.
PARAM n INT DEFAULT 15;

WITH d AS (
  SELECT date, avg(used_mw) AS used, avg(nuclear_mw) AS nuclear, avg(wind_mw) AS wind, avg(solar_mw) AS solar, avg(hydro_mw) AS hydro, avg(gas_mw) AS gas, avg(coal_mw) AS coal, avg(oil_mw) AS oil, avg(bioenergy_mw) AS bio, avg(net_imports_mw) AS net, avg(co2_g_kwh) AS co2
  FROM 's3://vent-data/serve/france_power.parquet' GROUP BY date
),
p AS (SELECT CASE WHEN lower($by) = 'month' THEN make_date(year(date), month(date), 1) ELSE make_date(year(date), 1, 1) END AS period, * FROM d)
SELECT period, count(*) AS days, sum(used) * 24 / 1000000 AS used_twh, sum(nuclear) * 24 / 1000000 AS nuclear_twh, sum(wind) * 24 / 1000000 AS wind_twh, sum(solar) * 24 / 1000000 AS solar_twh, sum(hydro) * 24 / 1000000 AS hydro_twh,
       sum(gas) * 24 / 1000000 AS gas_twh, sum(coal + oil) * 24 / 1000000 AS coal_oil_twh, sum(bio) * 24 / 1000000 AS bioenergy_twh, sum(net) * 24 / 1000000 AS net_imports_twh, avg(co2) AS co2_g_kwh
FROM p
GROUP BY period
ORDER BY period DESC
LIMIT $n;
