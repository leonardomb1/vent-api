-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The companies that owe the federal government the most, in Brazil or a state, by
-- all their debts or one kind, or found by name. Much of what the largest owe is
-- guaranteed, negotiated or disputed in court: see those columns. PGFN, each quarter.

-- all, tax, social_security, fgts or in_collection: what to sort by.
PARAM by STRING DEFAULT 'all';
-- Words in the company's name, accents and case aside; empty for all.
PARAM q STRING DEFAULT '';
-- The state, as its two letters; empty for all of Brazil.
PARAM uf STRING DEFAULT '';
-- How many companies to answer.
PARAM n INT DEFAULT 30;

SELECT cnpj_root, name, uf, debts, brl, tax_brl, social_security_brl, fgts_brl, in_collection_brl, negotiated_brl, guaranteed_or_suspended_brl, in_court_brl, oldest_on, quarter
FROM 's3://vent-data/serve/federal_debtors.parquet'
WHERE brl > 0 AND ($uf = '' OR uf = upper($uf)) AND ($q = '' OR upper(strip_accents(name)) LIKE '%' || upper(strip_accents($q)) || '%')
ORDER BY CASE lower($by) WHEN 'tax' THEN tax_brl WHEN 'social_security' THEN social_security_brl WHEN 'fgts' THEN fgts_brl WHEN 'in_collection' THEN in_collection_brl ELSE brl END DESC
LIMIT $n;
