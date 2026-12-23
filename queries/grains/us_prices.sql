-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Cash prices of soybeans, corn and wheat at US markets, by week, in dollars a bushel
-- and a tonne, with the basis: how far the price is from the futures. Only prices
-- USDA collects itself: Toledo since 2000, the Atlantic coast and South Dakota since 2019.

-- Soybeans, Corn or Wheat.
PARAM grain STRING DEFAULT 'Soybeans';
-- How many of the latest weeks.
PARAM weeks INT DEFAULT 12;

SELECT week_ending, commodity, market, price_kind, usd_bushel, usd_tonne, basis_usd_bushel, basis_usd_tonne, basis_contract
FROM 's3://vent-data/serve/us_grain_prices.parquet'
WHERE lower(commodity) LIKE '%' || lower($grain) || '%' AND week_ending >= current_date - INTERVAL ($weeks * 7 + 13) DAY
ORDER BY week_ending DESC, commodity, market;
