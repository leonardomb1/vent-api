-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The public contracts a company won across Europe since 2024, newest first: from
-- whom, for what, how much and against how many bids. A framework's amount is a
-- ceiling, often shared; some buyers do not tell the amount. Data from TED.

-- Words in the company's name.
PARAM q STRING DEFAULT 'siemens mobility';
-- The buyer's country by two letters; empty for all.
PARAM country STRING DEFAULT '';
-- How many contracts to answer.
PARAM n INT DEFAULT 25;

SELECT published, winner, winner_id, winner_country, buyer_country, buyer, COALESCE(lot_title, title) AS what, cpv, CASE WHEN share_eur > 1 THEN share_eur END AS share_eur, framework, bids, winners, notice_id
FROM 's3://vent-data/serve/eu_awards/'
WHERE lower(winner) LIKE '%' || replace(lower(trim($q)), ' ', '%') || '%' AND ($country = '' OR buyer_country = upper($country))
ORDER BY published DESC, notice_id
LIMIT $n;
