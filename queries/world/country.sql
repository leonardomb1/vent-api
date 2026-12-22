-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One indicator of one country year by year since 1960, beside another country's.
-- Find ids with world/find_indicator. Data from the World Bank (CC BY 4.0).

-- The indicator's id.
PARAM indicator_id STRING DEFAULT 'NY.GDP.MKTP.CD';
-- The country, as its three letters.
PARAM iso3 STRING DEFAULT 'BRA';
-- The other, as its three letters; WLD is the world.
PARAM versus STRING DEFAULT 'USA';
-- The first year.
PARAM from_year INT DEFAULT 2000;

SELECT year, max(CASE WHEN iso3 = upper($iso3) THEN value END) AS value, max(CASE WHEN iso3 = upper($versus) THEN value END) AS versus_value
FROM 's3://vent-data/serve/wdi_data.parquet'
WHERE indicator_id = upper($indicator_id) AND iso3 IN (upper($iso3), upper($versus)) AND year >= $from_year
GROUP BY year
ORDER BY year DESC;
