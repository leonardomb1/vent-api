-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One country's share of the world's exports (or imports) of a product group, year
-- by year since 1995, and its rank: how Brazil gained or lost a market. Data from
-- CEPII (BACI, Etalab open licence), by the 1992 list of products.

-- The product group's 4 digits: 1201 soy, 0901 coffee, 2601 iron ore, 1701 sugar, 0207 chicken, 8802 aircraft.
PARAM hs4 STRING DEFAULT '1201';
-- The country, as its three letters.
PARAM country STRING DEFAULT 'BRA';
-- export or import.
PARAM flow STRING DEFAULT 'export';

WITH t AS (
  SELECT year, country, usd, tonnes, sum(usd) OVER (PARTITION BY year) AS world, rank() OVER (PARTITION BY year ORDER BY usd DESC) AS place
  FROM 's3://vent-data/serve/world_trade_products.parquet'
  WHERE hs4 = $hs4 AND flow = lower($flow)
)
SELECT year, CAST(round(usd / 1e6, 1) AS DOUBLE) AS usd_million, CAST(round(world / 1e6, 1) AS DOUBLE) AS world_usd_million,
       CAST(round(100 * usd / world, 2) AS DOUBLE) AS share_pct, place, CAST(round(tonnes, 0) AS DOUBLE) AS tonnes
FROM t WHERE country = upper($country)
ORDER BY year DESC;
