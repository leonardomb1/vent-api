-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Foods, drugs and medical devices recalled in the US, newest first: product,
-- company, why and how grave (Class I may kill, III is unlikely to harm). Data from
-- openFDA; not to be relied on for medical decisions.

-- food, drug or device; empty for all.
PARAM kind STRING DEFAULT '';
-- Words in the product, company or reason; empty for all.
PARAM q STRING DEFAULT '';
-- I, II or III; empty for all.
PARAM class STRING DEFAULT '';
-- How many to answer.
PARAM n INT DEFAULT 20;

SELECT reported_on, kind, class, firm, product, reason, sold_in, status, country, recall_id
FROM 's3://vent-data/serve/us_recalls.parquet'
WHERE ($kind = '' OR kind = lower($kind)) AND ($class = '' OR class = 'Class ' || upper($class))
  AND ($q = '' OR lower(COALESCE(product, '') || ' ' || COALESCE(firm, '') || ' ' || COALESCE(reason, '')) LIKE '%' || lower($q) || '%')
ORDER BY reported_on DESC NULLS LAST, recall_id
LIMIT $n;
