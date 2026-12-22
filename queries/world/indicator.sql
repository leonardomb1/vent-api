-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One indicator across countries: each one's latest value since a year, highest
-- first. Find its id with world/find_indicator: GDP is NY.GDP.MKTP.CD, people
-- SP.POP.TOTL, inflation FP.CPI.TOTL.ZG, life expectancy SP.DYN.LE00.IN. Data from
-- the World Bank (CC BY 4.0).

-- The indicator's id.
PARAM indicator_id STRING DEFAULT 'NY.GDP.PCAP.CD';
-- No value older than this year.
PARAM since INT DEFAULT 2020;
-- A region, as 'Latin America & Caribbean'; empty for all.
PARAM region STRING DEFAULT '';
-- How many countries to answer.
PARAM n INT DEFAULT 50;

WITH v AS (
  SELECT iso3, year, value FROM 's3://vent-data/serve/wdi_data.parquet'
  WHERE indicator_id = upper($indicator_id) AND year >= $since
  QUALIFY row_number() OVER (PARTITION BY iso3 ORDER BY year DESC) = 1
)
SELECT c.country, v.iso3, v.year, v.value, c.region, c.income_group
FROM v JOIN 's3://vent-data/serve/wdi_countries.parquet' c ON c.iso3 = v.iso3
WHERE NOT c.is_group AND ($region = '' OR lower(c.region) = lower($region))
ORDER BY v.value DESC
LIMIT $n;
