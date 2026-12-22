-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What each Brazilian refinery took in and made in a year, by product, in
-- thousand m³. Data from ANP.

-- The year.
PARAM year INT DEFAULT 2025;
-- in for what was processed, out for what was made.
PARAM flow STRING DEFAULT 'out';
-- The refinery, as REPLAN or REDUC; empty for all.
PARAM refinery STRING DEFAULT '';

SELECT refinery, uf, product, CAST(round(sum(volume_m3) / 1000, 1) AS DOUBLE) AS volume_thousand_m3
FROM 's3://vent-data/serve/anp_refining.parquet'
WHERE year(month) = $year AND flow = lower($flow) AND ($refinery = '' OR upper(refinery) = upper($refinery))
GROUP BY refinery, uf, product
HAVING sum(volume_m3) > 0
ORDER BY volume_thousand_m3 DESC;
