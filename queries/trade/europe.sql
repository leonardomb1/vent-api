-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What the EU's countries or the UK buy from, or sell to, one country, by product
-- group, in a year: euros for the EU, pounds for the UK. Data from Eurostat
-- (Comext) and HM Revenue & Customs (Open Government Licence v3.0).

-- eu or uk.
PARAM market STRING DEFAULT 'eu';
-- The other country, as its two letters.
PARAM country STRING DEFAULT 'BR';
-- import or export, as the EU or the UK sees it.
PARAM flow STRING DEFAULT 'import';
-- One EU country, as its two letters (DE, NL, PT); empty for all.
PARAM eu_country STRING DEFAULT '';
-- The year, from 2018.
PARAM year INT DEFAULT 2026;
-- How many groups to answer.
PARAM n INT DEFAULT 20;

WITH t AS (
  SELECT substr(hs6, 1, 4) AS hs4, eur AS value, kg, month FROM 's3://vent-data/serve/eu_trade/${year}.parquet'
  WHERE lower($market) = 'eu' AND country = upper($country) AND flow = lower($flow) AND ($eu_country = '' OR eu_country = upper($eu_country))
  UNION ALL
  SELECT substr(hs6, 1, 4), gbp, kg, month FROM 's3://vent-data/serve/uk_trade/${year}.parquet'
  WHERE lower($market) = 'uk' AND country = upper($country) AND flow = lower($flow)
),
names AS (SELECT sh4, max(sh4_en) AS product FROM 's3://vent-data/serve/trade_ncm.parquet' GROUP BY sh4)
SELECT t.hs4, n.product, CAST(round(sum(t.value) / 1e6, 2) AS DOUBLE) AS million, CASE WHEN lower($market) = 'uk' THEN 'GBP' ELSE 'EUR' END AS currency,
       CAST(round(sum(t.kg) / 1000, 0) AS DOUBLE) AS tonnes, CAST(round(100 * sum(t.value) / sum(sum(t.value)) OVER (), 1) AS DOUBLE) AS share_pct, max(t.month) AS last_month
FROM t LEFT JOIN names n ON n.sh4 = t.hs4
GROUP BY t.hs4, n.product
ORDER BY million DESC
LIMIT $n;
