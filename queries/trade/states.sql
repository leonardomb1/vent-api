-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Which Brazilian states export or import a product most in a year. An export
-- counts where the goods were made or grown; ND is not declared, EX and ZN are
-- goods of foreign or special origin. Data from MDIC (Comex Stat).

-- The product's code, or its first digits for a group; empty for everything.
PARAM ncm STRING DEFAULT '1201';
-- export or import.
PARAM flow STRING DEFAULT 'export';
-- The year, from 1997.
PARAM year INT DEFAULT 2026;

SELECT uf, sum(usd) AS usd, CAST(round(sum(kg) / 1000.0, 1) AS DOUBLE) AS tonnes
FROM 's3://vent-data/serve/trade_monthly/${year}.parquet'
WHERE ($ncm = '' OR ncm LIKE $ncm || '%') AND flow = lower($flow)
GROUP BY uf
ORDER BY usd DESC;
