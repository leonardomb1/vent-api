-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What Brazil, or one state, exported or imported most in a year, to every
-- country or to one, by product group (the code's first 4 digits). Data from MDIC
-- (Comex Stat).

-- export or import.
PARAM flow STRING DEFAULT 'export';
-- The year, from 1997.
PARAM year INT DEFAULT 2026;
-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- The country, in English or Portuguese, or its three letters (CHN); empty for all.
PARAM country STRING DEFAULT '';
-- How many groups to answer.
PARAM n INT DEFAULT 20;

WITH t AS (
  SELECT m.ncm, sum(m.usd) AS usd, sum(m.kg) AS kg
  FROM 's3://vent-data/serve/trade_monthly/${year}.parquet' m
  WHERE m.flow = lower($flow) AND ($uf = '' OR m.uf = upper($uf))
    AND ($country = '' OR m.country_code IN (
      SELECT country_code FROM 's3://vent-data/serve/trade_country_names.parquet'
      WHERE lower(name_en) = lower($country) OR lower(name_pt) = lower($country) OR iso3 = upper($country)))
  GROUP BY m.ncm
),
g AS (
  SELECT substr(t.ncm, 1, 4) AS sh4, max(c.sh4_en) AS product, max(c.sh4_pt) AS produto, sum(t.usd) AS usd, sum(t.kg) AS kg
  FROM t LEFT JOIN 's3://vent-data/serve/trade_ncm.parquet' c ON c.ncm = t.ncm
  GROUP BY substr(t.ncm, 1, 4)
)
SELECT sh4, product, produto, usd, CAST(round(kg / 1000.0, 1) AS DOUBLE) AS tonnes,
       CAST(round(100.0 * usd / NULLIF(sum(usd) OVER (), 0), 1) AS DOUBLE) AS share_pct
FROM g
ORDER BY usd DESC
LIMIT $n;
