-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Electricity Brazil sold to and bought from Argentina, Uruguay and Paraguay,
-- month by month, in GWh. Itaipu's Paraguayan half is not here. Data from ONS
-- (CC BY).

-- The first year.
PARAM from_year INT DEFAULT 2024;

SELECT CAST(date_trunc('month', time) AS DATE) AS month, country,
       CAST(round(sum(CASE WHEN export_mw > 0 THEN export_mw ELSE 0 END) / 1000, 1) AS DOUBLE) AS sold_gwh,
       CAST(round(-sum(CASE WHEN export_mw < 0 THEN export_mw ELSE 0 END) / 1000, 1) AS DOUBLE) AS bought_gwh
FROM 's3://vent-data/serve/ons_foreign_exchange.parquet'
WHERE year(time) >= $from_year
GROUP BY CAST(date_trunc('month', time) AS DATE), country
ORDER BY month DESC, country;
