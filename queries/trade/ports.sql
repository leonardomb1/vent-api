-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What goes out or comes in by each Brazilian port, airport and border in a year:
-- dollars, tonnes, transport; or, with a product or a country, only that. The place
-- is the customs office that cleared the goods. Data from MDIC (Comex Stat).

-- export or import.
PARAM flow STRING DEFAULT 'export';
-- The year, from 1997.
PARAM year INT DEFAULT 2026;
-- Words in the office's name, as SANTOS or PARANAGUA; empty for all.
PARAM office STRING DEFAULT '';
-- The first digits of the product's code, up to 4; empty for all.
PARAM product STRING DEFAULT '';
-- sea, air, road, rail, river...; empty for all.
PARAM transport STRING DEFAULT '';
-- How many to answer.
PARAM n INT DEFAULT 25;

SELECT office, transport, CAST(round(sum(usd) / 1e6, 1) AS DOUBLE) AS usd_million, CAST(round(sum(kg) / 1000.0, 0) AS DOUBLE) AS tonnes,
       CAST(round(100.0 * sum(usd) / sum(sum(usd)) OVER (), 1) AS DOUBLE) AS share_pct, max(month) AS last_month
FROM 's3://vent-data/serve/trade_ports/${year}.parquet'
WHERE flow = lower($flow) AND ($office = '' OR office LIKE '%' || strip_accents(upper($office)) || '%') AND ($product = '' OR sh4 LIKE substr($product, 1, 4) || '%')
  AND ($transport = '' OR transport = lower($transport))
GROUP BY office, transport
ORDER BY usd_million DESC
LIMIT $n;
