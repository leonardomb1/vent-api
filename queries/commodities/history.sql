-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One commodity's monthly average price since 1960, newest first, in dollars of the
-- time. Names are in commodities/prices. Data from the World Bank (Pink Sheet, CC BY
-- 4.0).

-- The commodity as the World Bank names it: 'Crude oil, Brent', Gold, 'Iron ore, cfr spot', Soybeans, 'Coffee, Arabica', Copper...
PARAM commodity STRING DEFAULT 'Crude oil, Brent';
-- How many months to answer.
PARAM n INT DEFAULT 60;

SELECT month, price, unit FROM 's3://vent-data/serve/commodity_prices.parquet'
WHERE lower(commodity) = lower($commodity)
ORDER BY month DESC
LIMIT $n;
