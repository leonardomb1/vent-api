-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- How open public buying is in each European country: lots decided, how many bids
-- each drew, how many drew one bid alone, how many went to a company from abroad and
-- how many to nobody. Data from TED.

-- The first year, from 2024.
PARAM from_year INT DEFAULT 2025;
-- The start of a product code (CPV): 45 building works, 72 software; empty for all.
PARAM cpv STRING DEFAULT '';

WITH l AS (
  SELECT buyer_country, notice_id, lot, max(result) AS result, max(bids) AS bids, max(CASE WHEN winner_country <> buyer_country THEN 1 ELSE 0 END) AS abroad, max(CASE WHEN winner_size IN ('micro', 'small', 'medium', 'sme') THEN 1 WHEN winner_size IS NOT NULL THEN 0 END) AS small
  FROM 's3://vent-data/serve/eu_awards/' WHERE published >= make_date($from_year, 1, 1) AND ($cpv = '' OR cpv LIKE $cpv || '%')
  GROUP BY buyer_country, notice_id, lot
)
SELECT buyer_country, count(*) AS lots, median(CASE WHEN result = 'awarded' THEN bids END) AS median_bids,
       avg(CASE WHEN result = 'awarded' AND bids > 0 THEN CASE WHEN bids = 1 THEN 100.0 ELSE 0 END END) AS one_bid_pct, avg(CASE WHEN result = 'awarded' THEN abroad * 100.0 END) AS won_from_abroad_pct,
       avg(CASE WHEN result = 'awarded' THEN small * 100.0 END) AS won_by_small_firms_pct, avg(CASE WHEN result = 'awarded' THEN 0 WHEN result = 'not awarded' THEN 100.0 END) AS won_by_nobody_pct
FROM l
GROUP BY buyer_country
HAVING count(*) >= 100
ORDER BY lots DESC;
