-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The regions of a European country side by side: people, GDP per head in euros and
-- at equal prices against the EU's average (100), what people have to spend after
-- tax, and unemployment, each at its latest year. Data from Eurostat.

-- The country by two letters: DE, FR, ES, NO, IT; Greece is EL.
PARAM country STRING DEFAULT 'DE';
-- large region, region or small region: Germany's states are large regions, its
-- districts small ones; Spain's communities and Norway's regions are regions.
-- Incomes and jobs are not known for small ones.
PARAM level STRING DEFAULT 'region';
-- How many regions to answer, the richest first.
PARAM n INT DEFAULT 100;

WITH d AS (
  SELECT 'people' AS k, geo, date, value FROM 's3://vent-data/serve/eurostat_data/demo_r_pjanaggr3.parquet' WHERE series = 'A.NR.T.TOTAL' AND geo LIKE upper($country) || '%'
  UNION ALL SELECT CASE series WHEN 'A.EUR_HAB' THEN 'gdp' ELSE 'gdp_eu' END, geo, date, value FROM 's3://vent-data/serve/eurostat_data/nama_10r_3gdp.parquet' WHERE series IN ('A.EUR_HAB', 'A.PPS_HAB_EU27_2020') AND geo LIKE upper($country) || '%'
  UNION ALL SELECT 'income', geo, date, value FROM 's3://vent-data/serve/eurostat_data/nama_10r_2hhinc.parquet' WHERE series = 'A.EUR_HAB.BAL.B6N' AND geo LIKE upper($country) || '%'
  UNION ALL SELECT 'unemployment', geo, date, value FROM 's3://vent-data/serve/eurostat_data/lfst_r_lfu3rt.parquet' WHERE series = 'A.TOTAL.T.Y15-74.PC' AND geo LIKE upper($country) || '%'
),
v AS (SELECT k, geo, date, value FROM d WHERE date >= DATE '2020-01-01' QUALIFY row_number() OVER (PARTITION BY k, geo ORDER BY date DESC) = 1)
SELECT p.name AS region, v.geo, max(CASE WHEN k = 'people' THEN v.value END) AS people, max(CASE WHEN k = 'gdp' THEN v.value END) AS gdp_per_head_eur,
       max(CASE WHEN k = 'gdp_eu' THEN v.value END) AS gdp_per_head_eu_100, max(CASE WHEN k = 'income' THEN v.value END) AS income_per_head_eur,
       max(CASE WHEN k = 'unemployment' THEN v.value END) AS unemployment_pct, max(CASE WHEN k = 'gdp' THEN year(v.date) END) AS gdp_year
FROM v JOIN 's3://vent-data/serve/eurostat_places.parquet' p ON p.geo = v.geo
WHERE p.level = lower($level)
GROUP BY p.name, v.geo
ORDER BY gdp_per_head_eu_100 DESC NULLS LAST
LIMIT $n;
