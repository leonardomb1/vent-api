-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Fire hotspots per day, by biome. Data from INPE (Programa Queimadas).

-- How many days back (UTC days).
PARAM days INT DEFAULT 90;

SELECT CAST(time AS DATE) AS day_utc,
       count(*) AS hotspots,
       sum(CASE WHEN biome = 'Amazônia' THEN 1 ELSE 0 END) AS amazonia,
       sum(CASE WHEN biome = 'Cerrado' THEN 1 ELSE 0 END) AS cerrado,
       sum(CASE WHEN biome = 'Caatinga' THEN 1 ELSE 0 END) AS caatinga,
       sum(CASE WHEN biome = 'Mata Atlântica' THEN 1 ELSE 0 END) AS mata_atlantica,
       sum(CASE WHEN biome = 'Pantanal' THEN 1 ELSE 0 END) AS pantanal,
       sum(CASE WHEN biome = 'Pampa' THEN 1 ELSE 0 END) AS pampa
FROM 's3://vent-data/serve/fires.parquet'
WHERE time >= current_date - INTERVAL ($days) DAY
GROUP BY CAST(time AS DATE)
ORDER BY day_utc;
