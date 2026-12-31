-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The cheapest stations for one fuel in a Brazilian city, from ANP's survey of
-- the last days: each station's latest surveyed price, its name, brand and
-- address, cheapest first.

-- The city, as São Paulo; accents and case do not matter.
PARAM city STRING;
-- The state, as its two letters; '' for any.
PARAM state STRING DEFAULT '';
-- The product, as ANP names it (GASOLINA, ETANOL, DIESEL S10, ...).
PARAM product STRING DEFAULT 'GASOLINA';
-- How many days back.
PARAM days INT DEFAULT 14;
-- How many stations to answer.
PARAM n INT DEFAULT 10;

SELECT station, brand, street, street_number, district, city, state, cnpj, date, sale_price, unit
FROM 's3://vent-data/serve/anp_fuel_prices.parquet'
WHERE city = upper(strip_accents($city)) AND ($state = '' OR state = upper($state)) AND product = upper($product)
  AND date >= current_date - INTERVAL ($days) DAY
QUALIFY row_number() OVER (PARTITION BY cnpj ORDER BY date DESC) = 1
ORDER BY sale_price, station
LIMIT $n;
