-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Companies and people barred from government contracts or fined under Brazil's
-- anti-corruption law (the CGU's CEIS and CNEP lists), by name, CNPJ or CPF: the
-- sanction, who applied it, since when and until when, and any fine. Many bans
-- hold only for the agency that applied them: see scope.

-- Words in the name; a CNPJ (any branch finds the whole company); or a CPF, 11 digits.
PARAM q STRING;
-- Only sanctions in force today.
PARAM in_force BOOL DEFAULT true;
-- company, person, foreign, or any.
PARAM kind STRING DEFAULT 'any';
-- How many to answer.
PARAM n INT DEFAULT 50;

SELECT kind, sanctioned_id, name, list, sanction, starts_on, ends_on, fine_brl, agency, agency_uf, agency_level, scope, process, notes, list_day
FROM 's3://vent-data/serve/sanctions.parquet'
WHERE (upper(strip_accents(name)) LIKE '%' || upper(strip_accents($q)) || '%'
       OR sanctioned_id = translate(upper($q), './- ', '')
       OR (length(translate($q, './- ', '')) IN (8, 14) AND cnpj_root = substr(translate(upper($q), './- ', ''), 1, 8)))
  AND (NOT $in_force OR ends_on IS NULL OR ends_on >= current_date) AND ($kind = 'any' OR kind = $kind)
ORDER BY starts_on DESC, sanctioned_id
LIMIT $n;
