-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One statement of a Brazilian listed company, as filed with CVM, for its
-- latest reporting dates: income (DRE), balance sheet assets (BPA) or
-- liabilities and equity (BPP), cash flow (DFC_MI indirect, DFC_MD direct),
-- value added (DVA) or comprehensive income (DRA). Values in reais, the latest
-- filing version of each date, the filing's current period only (a quarterly
-- filing gives both the quarter and the year to date, told apart by
-- period_start). `depth` keeps the top account levels: 1 is totals only.

-- The company's CNPJ, 14 digits.
PARAM cnpj STRING;
-- The statement: DRE, BPA, BPP, DFC_MI, DFC_MD, DVA or DRA.
PARAM statement STRING DEFAULT 'DRE';
-- DFP for annual filings, ITR for quarterly ones.
PARAM filing STRING DEFAULT 'DFP';
-- Consolidated (true) or the company alone (false).
PARAM consolidated BOOL DEFAULT true;
-- How many account levels to keep (1 = totals).
PARAM depth INT DEFAULT 2;
-- How many reporting dates, newest first.
PARAM periods INT DEFAULT 5;

WITH s AS (
  SELECT ref_date, version, period_start, period_end, account, description, value
  FROM 's3://vent-data/serve/cvm_statements.parquet'
  WHERE cnpj_id = CAST($cnpj AS BIGINT) AND statement = upper($statement) AND filing = upper($filing)
    AND consolidated = $consolidated AND period = 'current'
    AND length(account) - length(replace(account, '.', '')) + 1 <= $depth
),
ranked AS (
  SELECT *,
         max(version) OVER (PARTITION BY ref_date) AS last_version,
         dense_rank() OVER (ORDER BY ref_date DESC) AS date_rank
  FROM s
)
SELECT ref_date, period_start, period_end, account, description, value
FROM ranked
WHERE version = last_version AND date_rank <= $periods
ORDER BY ref_date DESC, period_start, account;
