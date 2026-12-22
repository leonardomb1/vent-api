-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The largest investment fund classes by net assets on the latest day CVM's
-- daily report covers in full, with their name, classification, shareholders
-- and the day's net flow. Optionally only one CVM classification (Renda Fixa,
-- Ações, Multimercado, Cambial, ...).

-- How many funds to answer.
PARAM n INT DEFAULT 20;
-- A CVM classification to keep, as CVM writes it; '' keeps every one.
PARAM classification STRING DEFAULT '';

WITH days AS (
  SELECT date, count(*) AS reports
  FROM 's3://vent-data/serve/cvm_fund_quotes.parquet'
  WHERE date >= current_date - INTERVAL 14 DAY
  GROUP BY date
),
latest AS (
  SELECT max(date) AS date FROM days WHERE reports >= 0.8 * (SELECT max(reports) FROM days)
)
SELECT q.date, q.cnpj, c.name, c.classification, c.anbima_classification, q.net_assets, q.shareholders,
       q.inflows - q.outflows AS net_flow
FROM 's3://vent-data/serve/cvm_fund_quotes.parquet' q
JOIN 's3://vent-data/serve/cvm_fund_classes.parquet' c ON c.cnpj = q.cnpj
WHERE q.date = (SELECT date FROM latest) AND q.subclass = ''
  AND ($classification = '' OR c.classification = $classification)
ORDER BY q.net_assets DESC
LIMIT $n;
