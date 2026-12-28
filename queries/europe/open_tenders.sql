-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Public tenders open now across Europe, from the EU's journal: the EU's countries,
-- Norway, Switzerland, Iceland and others, above the size that must be published
-- there. Those closing soonest come first. The notice is at
-- https://ted.europa.eu/en/notice/-/detail/ and its number. Data from TED.

-- The buyer's country by two letters (Greece is GR); empty for all.
PARAM country STRING DEFAULT 'DE';
-- Words in the title, in the buyer's language; empty for any.
PARAM q STRING DEFAULT '';
-- The start of a product code (CPV): 45 building works, 72 software, 33 medical.
PARAM cpv STRING DEFAULT '';
-- Only those worth at least this many euros; those that do not say are left out then.
PARAM min_eur DOUBLE DEFAULT 0;
-- How many to answer.
PARAM n INT DEFAULT 25;

SELECT deadline, buyer_country, buyer, title, cpv, nature, estimated_eur, lots, eu_funded, published, notice_id
FROM 's3://vent-data/serve/eu_tenders/'
WHERE deadline >= current_date AND published >= current_date - INTERVAL 400 DAY AND ($country = '' OR buyer_country = upper($country)) AND ($cpv = '' OR cpv LIKE $cpv || '%')
  AND ($q = '' OR lower(title) LIKE '%' || replace(lower(trim($q)), ' ', '%') || '%') AND ($min_eur <= 0 OR estimated_eur >= $min_eur)
ORDER BY deadline, estimated_eur DESC NULLS LAST
LIMIT $n;
