-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The communes of a French department by what homes sell for: the median price of a
-- square metre in the last year known and how it moved against the year before.
-- Those with few sales are left out. Data from the tax office (DVF).

-- The department's number, as 33, 69 or 2A.
PARAM department STRING DEFAULT '69';
-- flat or house.
PARAM what STRING DEFAULT 'flat';
-- The fewest sales in the year.
PARAM min_sales INT DEFAULT 20;
-- How many communes to answer, the dearest first.
PARAM n INT DEFAULT 50;

WITH s AS (SELECT commune, year(date) AS y, max(year(date)) OVER () AS last_year, eur_m2, eur FROM 's3://vent-data/serve/france_property_sales/' WHERE department = upper($department) AND what = lower($what) AND eur_m2 IS NOT NULL)
SELECT commune, max(last_year) AS year, sum(CASE WHEN y = last_year THEN 1 ELSE 0 END) AS sales, median(CASE WHEN y = last_year THEN eur_m2 END) AS median_eur_m2, median(CASE WHEN y = last_year - 1 THEN eur_m2 END) AS year_before,
       (median(CASE WHEN y = last_year THEN eur_m2 END) / median(CASE WHEN y = last_year - 1 THEN eur_m2 END) - 1) * 100 AS change_pct, median(CASE WHEN y = last_year THEN eur END) AS median_price_eur
FROM s WHERE y >= last_year - 1
GROUP BY commune
HAVING sum(CASE WHEN y = last_year THEN 1 ELSE 0 END) >= $min_sales
ORDER BY median_eur_m2 DESC
LIMIT $n;
