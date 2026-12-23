-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What cities of São Paulo state paid for something: the winning offers of their
-- tenders whose lot or item has the words asked, latest tender first, with the
-- estimate and how many bid. Look at price_of: 'unit' is the price of one, 'lot' of
-- the whole lot. All cities but the capital, 2018 to 2025. Data from the state
-- audit court (TCE-SP), as each city typed it.

-- Words in the lot or item, in Portuguese, accents and case aside.
PARAM q STRING;
-- The year of the tender.
PARAM year INT DEFAULT 2025;
-- The city's IBGE code, 7 digits (cities/search finds it); 0 for any.
PARAM municipality_id INT DEFAULT 0;
-- How many offers to answer.
PARAM n INT DEFAULT 30;

WITH o AS (
  SELECT municipality_id, municipality, body, tender_id, method, lot, item, quantity, unit, estimated_unit_brl, offer_brl, price_of, bidder, bidder_id, notice_on, result,
         count(*) OVER (PARTITION BY municipality_id, body, tender_id, lot) AS offers
  FROM 's3://vent-data/serve/sp_tender_offers/${year}.parquet'
  WHERE ($municipality_id = 0 OR municipality_id = $municipality_id)
    AND (upper(strip_accents(lot)) LIKE '%' || upper(strip_accents($q)) || '%' OR upper(strip_accents(item)) LIKE '%' || upper(strip_accents($q)) || '%')
)
SELECT notice_on, municipality, body, lot, item, quantity, unit, estimated_unit_brl, offer_brl, price_of, bidder AS winner, bidder_id AS winner_id, offers, method, tender_id
FROM o WHERE result = 'won'
ORDER BY notice_on DESC NULLS LAST, tender_id, lot
LIMIT $n;
