-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- A grain at a glance: its world price, what farmers get in Brazil, Brazil's harvest,
-- use, exports and stocks this season and last, exports so far this year and who buys
-- them, the world's largest producers, exporters and stocks, and what China has bought
-- in the US. One line a figure, with its period and source. Conab's figures may not be
-- used for profit. World Bank, Conab, MDIC and USDA.

-- soy, corn, wheat, rice or beans.
PARAM grain STRING DEFAULT 'soy';

WITH names (grain, world_name, conab, usda, trade, us_name) AS (
  VALUES ('soy', 'Soybeans', 'SOJA', 'Oilseed, Soybean', 'soybeans', 'Soybeans'), ('corn', 'Maize', 'MILHO', 'Corn', 'corn', 'Corn'), ('wheat', 'Wheat, US HRW', 'TRIGO', 'Wheat', 'wheat', 'Wheat'),
         ('rice', 'Rice, Thai 5%', 'ARROZ', 'Rice, Milled', 'rice', '-'), ('beans', '-', 'FEIJAO', '-', 'beans', '-')
),
k AS (SELECT * FROM names WHERE grain = CASE lower($grain) WHEN 'soja' THEN 'soy' WHEN 'soybeans' THEN 'soy' WHEN 'milho' THEN 'corn' WHEN 'maize' THEN 'corn' WHEN 'trigo' THEN 'wheat' WHEN 'arroz' THEN 'rice' WHEN 'feijao' THEN 'beans' ELSE lower($grain) END),
wp AS (
  SELECT p.month, p.price, p.unit, lag(p.price, 12) OVER (ORDER BY p.month) AS before, row_number() OVER (ORDER BY p.month DESC) AS back
  FROM 's3://vent-data/serve/commodity_prices.parquet' p JOIN k ON p.commodity = k.world_name
),
fp AS (
  SELECT p.month, median(p.brl_per_kg) AS brl_kg, row_number() OVER (ORDER BY p.month DESC) AS back
  FROM 's3://vent-data/serve/conab_prices_monthly.parquet' p JOIN k ON p.product = k.conab WHERE p.level = 'received by farmer' GROUP BY p.month
),
s AS (
  SELECT s.*, row_number() OVER (ORDER BY s.crop_year DESC) AS back FROM 's3://vent-data/serve/conab_supply.parquet' s JOIN k ON s.product = k.conab
),
sl AS (
  SELECT back, crop_year, l.n, l.metric, CASE l.n WHEN 1 THEN output_thousand_t WHEN 2 THEN use_thousand_t WHEN 3 THEN exports_thousand_t WHEN 4 THEN imports_thousand_t ELSE closing_stock_thousand_t END / 1000 AS v
  FROM s CROSS JOIN (VALUES (1, 'harvest'), (2, 'use in Brazil'), (3, 'exports'), (4, 'imports'), (5, 'closing stock')) AS l(n, metric) WHERE back <= 2
),
t AS (
  SELECT t.month, t.country, sum(t.tonnes) / 1e6 AS mt, sum(CAST(t.usd AS DOUBLE)) / 1e9 AS bn
  FROM 's3://vent-data/serve/brazil_grain_trade.parquet' t JOIN k ON t.product = k.trade
  WHERE t.month >= current_date - INTERVAL 30 MONTH AND t.flow = 'export' GROUP BY t.month, t.country
),
last_month AS (SELECT max(month) AS m FROM t),
yr AS (
  SELECT sum(CASE WHEN t.month > l.m - INTERVAL 12 MONTH THEN mt END) AS mt, sum(CASE WHEN t.month > l.m - INTERVAL 12 MONTH THEN bn END) AS bn,
         sum(CASE WHEN t.month <= l.m - INTERVAL 12 MONTH AND t.month > l.m - INTERVAL 24 MONTH THEN mt END) AS mt_before, max(l.m) AS m
  FROM t CROSS JOIN last_month l
),
buyers AS (
  SELECT t.country, sum(t.mt) AS mt, row_number() OVER (ORDER BY sum(t.mt) DESC) AS place
  FROM t CROSS JOIN last_month l WHERE t.month > l.m - INTERVAL 12 MONTH GROUP BY t.country
),
w AS (
  SELECT u.country, u.market_year, u.measure, CASE WHEN u.unit LIKE '%1000 MT%' THEN u.value / 1000 ELSE u.value END AS mt, u.unit,
         row_number() OVER (PARTITION BY u.measure ORDER BY u.value DESC) AS place
  FROM 's3://vent-data/serve/usda_psd.parquet' u JOIN k ON u.commodity = k.usda
  WHERE u.measure IN ('Production', 'Exports', 'Ending Stocks') AND u.market_year = (SELECT max(market_year) FROM 's3://vent-data/serve/usda_psd.parquet' WHERE commodity = 'Corn')
),
us AS (
  SELECT x.week_ending, x.season, sum(x.shipped_season_t) / 1e6 AS shipped, sum(x.sold_not_shipped_t) / 1e6 AS waiting, row_number() OVER (ORDER BY x.week_ending DESC, x.season DESC) AS back
  FROM 's3://vent-data/serve/us_grain_sales.parquet' x JOIN k ON x.commodity = k.us_name
  WHERE x.country LIKE 'CHINA%' AND x.week_ending >= current_date - INTERVAL 60 DAY GROUP BY x.week_ending, x.season
),
lines AS (
  SELECT 10 AS o, 'price' AS topic, 'world price' AS figure, round(price, 2) AS value, unit, CAST(month AS VARCHAR) AS period, round(100 * (price / before - 1), 1) AS change_pct, 'World Bank' AS source FROM wp WHERE back = 1
  UNION ALL SELECT 11, 'price', 'paid to farmers in Brazil, middle state', round(brl_kg * 1000, 2), 'BRL a tonne', CAST(month AS VARCHAR), NULL, 'Conab' FROM fp WHERE back = 1
  UNION ALL SELECT 12, 'price', 'paid to farmers in Brazil, middle state', round(brl_kg * 60, 2), 'BRL a 60 kg sack', CAST(month AS VARCHAR), NULL, 'Conab' FROM fp WHERE back = 1
  UNION ALL SELECT 20 + a.n, 'Brazil this season', a.metric, round(a.v, 2), 'million tonnes', a.crop_year, round(100 * (a.v / NULLIF(b.v, 0) - 1), 1), 'Conab' FROM sl a LEFT JOIN sl b ON b.n = a.n AND b.back = 2 WHERE a.back = 1
  UNION ALL SELECT 30, 'Brazil exports, last 12 months', 'all countries', round(mt, 2), 'million tonnes', 'to ' || CAST(m AS VARCHAR), round(100 * (mt / mt_before - 1), 1), 'MDIC' FROM yr
  UNION ALL SELECT 31, 'Brazil exports, last 12 months', 'all countries', round(bn, 2), 'USD billion', 'to ' || CAST(m AS VARCHAR), NULL, 'MDIC' FROM yr
  UNION ALL SELECT 32, 'Brazil exports, last 12 months', 'average price', round(1000 * bn / NULLIF(mt, 0), 2), 'USD a tonne', 'to ' || CAST(m AS VARCHAR), NULL, 'MDIC' FROM yr
  UNION ALL SELECT 32 + b.place, 'Brazil exports, last 12 months', b.country, round(b.mt, 2), 'million tonnes', 'to ' || CAST(y.m AS VARCHAR), NULL, 'MDIC' FROM buyers b CROSS JOIN yr y WHERE b.place <= 5
  UNION ALL SELECT CASE measure WHEN 'Production' THEN 50 WHEN 'Exports' THEN 60 ELSE 70 END + place, CASE measure WHEN 'Production' THEN 'world, largest producers' WHEN 'Exports' THEN 'world, largest exporters' ELSE 'world, largest stocks' END,
         country, round(mt, 2), 'million tonnes', CAST(market_year AS VARCHAR) || '/' || CAST(market_year + 1 AS VARCHAR), NULL, 'USDA' FROM w WHERE place <= 4
  UNION ALL SELECT 80, 'China buying in the US', 'shipped this season', round(shipped, 2), 'million tonnes', season || ' to ' || CAST(week_ending AS VARCHAR), NULL, 'USDA' FROM us WHERE back = 1
  UNION ALL SELECT 81, 'China buying in the US', 'sold, not yet shipped', round(waiting, 2), 'million tonnes', season || ' to ' || CAST(week_ending AS VARCHAR), NULL, 'USDA' FROM us WHERE back = 1
)
SELECT topic, figure, value, unit, period, change_pct, source FROM lines ORDER BY o;
