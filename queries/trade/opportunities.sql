-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What a country buys from the world and hardly from Brazil, though Brazil sells it
-- well elsewhere: its imports by product, Brazil's share of them and Brazil's share
-- of the world's. A large gap is a market to look into, not a promise: distance,
-- tariffs, health rules and quality may explain it. Data from CEPII (BACI, Etalab
-- open licence).

-- The buyer, as its three letters.
PARAM country STRING DEFAULT 'IND';
-- The seller, as its three letters.
PARAM seller STRING DEFAULT 'BRA';
-- The year, 2017 to 2024.
PARAM year INT DEFAULT 2024;
-- The seller's least share of the world's exports, in %.
PARAM min_world_share DOUBLE DEFAULT 5.0;
-- How many products to answer.
PARAM n INT DEFAULT 25;

WITH t AS (SELECT hs6, exporter, importer, usd FROM 's3://vent-data/serve/world_trade/${year}.parquet'),
p AS (
  SELECT hs6, sum(usd) AS world, sum(CASE WHEN exporter = upper($seller) THEN usd ELSE 0 END) AS sold,
         sum(CASE WHEN importer = upper($country) THEN usd ELSE 0 END) AS bought,
         sum(CASE WHEN importer = upper($country) AND exporter = upper($seller) THEN usd ELSE 0 END) AS bought_from
  FROM t GROUP BY hs6
)
SELECT p.hs6, c.name AS product, CAST(round(p.bought / 1e6, 1) AS DOUBLE) AS buys_usd_million, CAST(round(100 * p.bought_from / p.bought, 1) AS DOUBLE) AS sellers_share_there_pct,
       CAST(round(100 * p.sold / p.world, 1) AS DOUBLE) AS sellers_share_of_world_pct,
       CAST(round((p.sold / p.world * p.bought - p.bought_from) / 1e6, 1) AS DOUBLE) AS gap_usd_million
FROM p LEFT JOIN 's3://vent-data/serve/world_trade_codes.parquet' c ON c.hs6 = p.hs6
WHERE p.bought > 0 AND 100 * p.sold / p.world >= $min_world_share AND p.sold / p.world > p.bought_from / p.bought
ORDER BY gap_usd_million DESC
LIMIT $n;
