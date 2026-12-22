-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Tenders of Brazil's governments still taking offers, the soonest to close first:
-- buyer, what for, the value estimated, until when (Brasília time) and the page
-- with its documents. All of Brazil, refreshed through the day. Data from the PNCP.

-- Words in what is bought, in Portuguese, accents and case aside; '' for any.
PARAM q STRING DEFAULT '';
-- The state, as its two letters; '' for any.
PARAM uf STRING DEFAULT '';
-- The city's IBGE code, 7 digits (cities/search finds it); 0 for any.
PARAM municipality_id INT DEFAULT 0;
-- The least estimated value in reais; over 0, tenders with a secret value are left out.
PARAM min_brl FLOAT DEFAULT 0;
-- How many tenders to answer.
PARAM n INT DEFAULT 30;

SELECT closes_at, buyer, buyer_level, municipality, uf, method, subject, estimated_brl, price_register, opens_at, url, tender_id
FROM 's3://vent-data/serve/open_tenders.parquet'
WHERE closes_at > from_utc_timestamp(now(), 'America/Sao_Paulo') AND ($uf = '' OR uf = upper($uf)) AND ($municipality_id = 0 OR municipality_id = $municipality_id)
  AND ($min_brl = 0 OR estimated_brl >= $min_brl)
  AND upper(strip_accents(subject)) LIKE '%' || upper(strip_accents($q)) || '%'
ORDER BY closes_at, tender_id
LIMIT $n;
