-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds Brazilian companies and sole traders by name, largest capital first:
-- each one's cnpj_root (the first 8 characters of its CNPJs, which
-- registry/<cnpj>, its branches and its partners take), legal nature, capital
-- and size. By how the name starts it takes a second or two; anywhere in the
-- name, about 10 seconds, and companies alone are searched.

-- The registered name's first words, accents and case aside, such as magazine luiza.
PARAM q STRING;
-- Whether the words may be anywhere in the name, in that order.
PARAM anywhere BOOL DEFAULT false;
-- Whether to answer sole traders too.
PARAM people BOOL DEFAULT true;
-- How many to answer.
PARAM n INT DEFAULT 20;

SELECT cnpj_root, name, person = 1 AS is_person, nature, capital_brl, size, simples, mei, as_of
FROM 's3://vent-data/serve/cnpj_companies_by_name.parquet'
WHERE person <= CASE WHEN $people AND NOT $anywhere THEN 1 ELSE 0 END
  AND name >= CASE WHEN $anywhere THEN '' ELSE upper(strip_accents($q)) END
  AND name < CASE WHEN $anywhere THEN '~~' ELSE upper(strip_accents($q)) || '~' END
  AND name LIKE '%' || replace(upper(strip_accents($q)), ' ', '%') || '%'
ORDER BY capital_brl DESC, cnpj_root
LIMIT $n;
