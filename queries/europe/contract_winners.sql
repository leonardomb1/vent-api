-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Who wins Europe's public contracts, since 2024: companies by what they won in a
-- country and a line of business. The amount leaves out frameworks, whose figures
-- are ceilings, and slips of a billion euros or more; many buyers give no amount,
-- so contracts counts more. A company under two numbers has two rows. Data from TED.

-- The buyer's country by two letters; empty for all.
PARAM country STRING DEFAULT 'ES';
-- The start of a product code (CPV): 45 building works, 72 software, 33 medical.
PARAM cpv STRING DEFAULT '72';
-- The first year.
PARAM from_year INT DEFAULT 2025;
-- How many companies to answer.
PARAM n INT DEFAULT 25;

SELECT mode(winner) AS winner, winner_id, mode(winner_country) AS winner_country, count(DISTINCT notice_id || lot) AS lots_won, count(DISTINCT buyer) AS buyers,
       sum(CASE WHEN summable THEN share_eur END) AS amount_eur, avg(bids) AS average_bids, max(published) AS last_win
FROM 's3://vent-data/serve/eu_awards/'
WHERE winner_id IS NOT NULL AND published >= make_date($from_year, 1, 1) AND ($country = '' OR buyer_country = upper($country)) AND ($cpv = '' OR cpv LIKE $cpv || '%')
GROUP BY winner_id
ORDER BY amount_eur DESC NULLS LAST
LIMIT $n;
