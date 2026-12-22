-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Fire hotspots over the last days, by state and biome, most first, with the
-- fire radiative power summed. Data from INPE (Programa Queimadas).

-- How many days back (UTC days).
PARAM days INT DEFAULT 7;

SELECT state, biome, count(*) AS hotspots,
       CAST(round(sum(frp_mw), 0) AS DOUBLE) AS total_frp_mw,
       max(days_without_rain) AS max_days_without_rain
FROM 's3://vent-data/serve/fires.parquet'
WHERE time >= current_date - INTERVAL ($days) DAY
GROUP BY state, biome
ORDER BY hotspots DESC;
