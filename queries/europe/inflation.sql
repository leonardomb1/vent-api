-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Prices against a year before, in per cent, month by month: Germany, France, Spain,
-- Norway, the euro area and the EU side by side. The harmonised index (HICP), made
-- the same way everywhere. Data from Eurostat.

-- What is bought: TOTAL, FOOD, NRG (energy), SERV (services), IGD (industrial goods),
-- or a group: CP01 food, CP04 housing, CP07 transport, CP11 restaurants and hotels.
PARAM item STRING DEFAULT 'TOTAL';
-- How many months to answer.
PARAM n INT DEFAULT 24;

SELECT date AS month, max(CASE WHEN geo = 'DE' THEN value END) AS germany, max(CASE WHEN geo = 'FR' THEN value END) AS france,
       max(CASE WHEN geo = 'ES' THEN value END) AS spain, max(CASE WHEN geo = 'NO' THEN value END) AS norway,
       max(CASE WHEN geo = 'EA' THEN value END) AS euro_area, max(CASE WHEN geo = 'EU' THEN value END) AS eu
FROM 's3://vent-data/serve/eurostat_data/prc_hicp_minr.parquet'
WHERE series = 'M.RCH_A.' || upper($item) AND geo IN ('DE', 'FR', 'ES', 'NO', 'EA', 'EU')
GROUP BY date
ORDER BY date DESC
LIMIT $n;
