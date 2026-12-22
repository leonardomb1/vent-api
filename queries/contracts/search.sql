-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds Brazilian government contracts by what they are for, largest first:
-- buyer, supplier, value and term (PNCP). Values are as each body typed them.

-- Words in the contract's subject, in Portuguese, accents and case aside.
PARAM q STRING;
-- The state, as its two letters; '' for any.
PARAM uf STRING DEFAULT '';
-- How many days back.
PARAM days INT DEFAULT 30;
-- How many contracts to answer.
PARAM n INT DEFAULT 30;

SELECT published_on, buyer, buyer_level, municipality, uf, supplier, supplier_id, subject, total_brl, starts_on, ends_on, contract_id
FROM 's3://vent-data/serve/public_contracts.parquet'
WHERE published_on >= current_date - INTERVAL ($days) DAY AND ($uf = '' OR uf = upper($uf))
  AND upper(strip_accents(subject)) LIKE '%' || upper(strip_accents($q)) || '%'
ORDER BY total_brl DESC, contract_id
LIMIT $n;
