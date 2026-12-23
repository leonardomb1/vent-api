-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The strongest magnetic storm days since 1932, or since a given year: the day's
-- highest Kp, its storm class (G1 to G5) and its mean ap. Data from GFZ Helmholtz
-- Centre for Geosciences, CC BY 4.0; Matzka et al. (2021), doi:10.1029/2020SW002641.

-- From this year on.
PARAM since INT DEFAULT 1932;
-- How many days to answer.
PARAM n INT DEFAULT 20;

SELECT CAST(starts_at AS DATE) AS day, max(kp) AS highest_kp, max(storm_g) AS storm_g, sum(CASE WHEN storm_g > 0 THEN 3 ELSE 0 END) AS storm_hours, CAST(round(avg(ap), 0) AS INT) AS mean_ap
FROM 's3://vent-data/serve/kp_index.parquet'
WHERE starts_at >= make_date($since, 1, 1)
GROUP BY CAST(starts_at AS DATE)
ORDER BY mean_ap DESC, day
LIMIT $n;
