-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What a Brazilian city's public bodies contract (city, state and federal ones
-- there), by buyer: contracts published in the last days, their total and median
-- value, and distinct suppliers (PNCP). Bodies type the values themselves, now
-- and then with zeros too many: read the total beside the median.

-- The city's IBGE code, 7 digits (cities/search finds it).
PARAM municipality_id INT;
-- How many days back.
PARAM days INT DEFAULT 90;
-- How many buyers to answer.
PARAM n INT DEFAULT 30;

SELECT buyer, buyer_level, count(*) AS contracts, count(DISTINCT supplier_root) AS suppliers, sum(total_brl) AS total_brl, median(total_brl) AS median_brl, max(published_on) AS latest
FROM 's3://vent-data/serve/public_contracts.parquet'
WHERE municipality_id = $municipality_id AND published_on >= current_date - INTERVAL ($days) DAY AND NOT is_revenue
GROUP BY buyer, buyer_level
ORDER BY contracts DESC, buyer
LIMIT $n;
