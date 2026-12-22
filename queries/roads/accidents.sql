-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Accidents on Brazil's federal highways by year or month: how many, how many
-- people killed and badly hurt, for the country, a state or one highway, from
-- 2017 (highway police, PRF).

-- The state, as its two letters; '' for any.
PARAM uf STRING DEFAULT '';
-- The highway's number, such as 116 for the BR-116; 0 for any.
PARAM highway INT DEFAULT 0;
-- year or month.
PARAM by STRING DEFAULT 'year';

SELECT CASE WHEN $by = 'month' THEN strftime(date, '%Y-%m') ELSE strftime(date, '%Y') END AS period,
       count(*) AS accidents, sum(killed) AS killed, sum(badly_hurt) AS badly_hurt, sum(lightly_hurt) AS lightly_hurt,
       max(date) AS until
FROM 's3://vent-data/serve/road_accidents.parquet'
WHERE ($uf = '' OR uf = upper($uf)) AND ($highway = 0 OR highway = $highway)
GROUP BY 1
ORDER BY 1 DESC;
