-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The deadliest 10 km stretches of Brazil's federal highways over the last
-- years: accidents, people killed and badly hurt, the commonest cause, and where
-- (highway police, PRF).

-- The state, as its two letters; '' for any.
PARAM uf STRING DEFAULT '';
-- How many years back.
PARAM years INT DEFAULT 3;
-- How many stretches to answer.
PARAM n INT DEFAULT 20;

SELECT uf, highway, CAST(floor(km / 10) * 10 AS INT) AS from_km, count(*) AS accidents, sum(killed) AS killed, sum(badly_hurt) AS badly_hurt,
       mode(cause) AS commonest_cause, mode(municipality) AS city, round(avg(lat), 4) AS lat, round(avg(lon), 4) AS lon
FROM 's3://vent-data/serve/road_accidents.parquet'
WHERE date >= current_date - INTERVAL ($years) YEAR AND ($uf = '' OR uf = upper($uf)) AND km IS NOT NULL AND highway > 0
GROUP BY uf, highway, from_km
ORDER BY killed DESC, badly_hurt DESC, accidents DESC
LIMIT $n;
