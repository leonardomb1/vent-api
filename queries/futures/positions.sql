-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Who is long and short in a US commodity future, week by week: funds (managed
-- money), producers and swap dealers, in contracts, with each group's net. Data
-- from CFTC (Commitments of Traders, futures only).

-- Letters in the market's name, as GOLD, CRUDE OIL, SOYBEANS, COFFEE, CORN or
-- COPPER.
PARAM market STRING DEFAULT 'GOLD - COMMODITY';
-- How many lines to answer.
PARAM n INT DEFAULT 26;

SELECT date, market, open_interest, funds_long, funds_short, funds_long - funds_short AS funds_net,
       producers_long - producers_short AS producers_net, swap_dealers_long - swap_dealers_short AS swap_dealers_net, contract_size, contract_code
FROM 's3://vent-data/serve/cftc_positions.parquet'
WHERE upper(market) LIKE '%' || upper($market) || '%'
ORDER BY date DESC, open_interest DESC
LIMIT $n;
