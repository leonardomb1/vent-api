-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Checks a list of Brazilian companies for federal debts, one line each: whether the
-- federal debt office (PGFN) lists it as a debtor, how much it owes in taxes, social
-- security and FGTS, how much of that is being collected, negotiated, or guaranteed or
-- suspended, and how many bans from government contracts it has in force. A first
-- screening, not a certificate (CND): debts not yet sent to PGFN, and those to states,
-- cities and labour courts, are not in it. PGFN, each quarter; CGU.

-- The CNPJs, comma-separated; any branch's stands for the whole company. One without 14
-- or 8 characters (as when a spreadsheet drops its first zero) is answered as not valid.
PARAM cnpjs STRING;

WITH listed AS (
  SELECT DISTINCT trim(c) AS cnpj, CASE WHEN length(translate(c, './- ', '')) IN (8, 14) THEN substr(translate(upper(c), './- ', ''), 1, 8) END AS cnpj_root
  FROM (SELECT $cnpjs AS list FROM RANGE(1)) x CROSS JOIN UNNEST(SPLIT(list, ',')) AS c
  WHERE trim(c) <> ''
),
asked AS (SELECT DISTINCT cnpj_root FROM listed WHERE cnpj_root IS NOT NULL),
d AS (SELECT f.* FROM 's3://vent-data/serve/federal_debtors.parquet' f JOIN asked a ON a.cnpj_root = f.cnpj_root),
r AS (SELECT c.cnpj_root, c.company AS name FROM 's3://vent-data/serve/cnpj_companies.parquet' c JOIN asked a ON a.cnpj_root = c.cnpj_root),
s AS (SELECT cnpj_root, count(*) AS bans FROM 's3://vent-data/serve/sanctions.parquet' WHERE cnpj_root IS NOT NULL AND (ends_on IS NULL OR ends_on >= current_date) GROUP BY cnpj_root)
SELECT l.cnpj, l.cnpj_root IS NOT NULL AS valid, coalesce(r.name, d.name) AS name, CASE WHEN l.cnpj_root IS NOT NULL THEN r.cnpj_root IS NOT NULL END AS in_registry,
       CASE WHEN l.cnpj_root IS NOT NULL THEN d.cnpj_root IS NOT NULL END AS has_federal_debts, CASE WHEN l.cnpj_root IS NOT NULL THEN coalesce(d.debts, 0) END AS debts,
       d.brl, d.tax_brl, d.social_security_brl, d.fgts_brl, d.in_collection_brl, d.negotiated_brl, d.guaranteed_or_suspended_brl,
       d.others_debts AS answers_for_others_debts, CASE WHEN l.cnpj_root IS NOT NULL THEN coalesce(s.bans, 0) END AS bans_in_force, d.quarter
FROM listed l LEFT JOIN d ON d.cnpj_root = l.cnpj_root LEFT JOIN r ON r.cnpj_root = l.cnpj_root LEFT JOIN s ON s.cnpj_root = l.cnpj_root
ORDER BY valid, coalesce(d.in_collection_brl, 0) DESC, l.cnpj;
