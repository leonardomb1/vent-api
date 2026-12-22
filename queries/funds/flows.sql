-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Money moving into and out of Brazilian investment funds: day by day, per CVM
-- classification, the sum of every fund class's inflows, outflows and net flow
-- and their net assets, from CVM's daily reports.

-- How many days back.
PARAM days INT DEFAULT 30;

WITH r AS (
  SELECT q.date, coalesce(c.classification, 'unclassified') AS classification,
         q.inflows, q.outflows, q.net_assets AS assets
  FROM 's3://vent-data/serve/cvm_fund_quotes.parquet' q
  LEFT JOIN 's3://vent-data/serve/cvm_fund_classes.parquet' c ON c.cnpj = q.cnpj
  WHERE q.date >= current_date - INTERVAL ($days) DAY AND q.subclass = ''
)
SELECT date, classification, count(*) AS funds, sum(inflows) AS inflows, sum(outflows) AS outflows,
       sum(inflows) - sum(outflows) AS net_flow, sum(assets) AS net_assets
FROM r
GROUP BY date, classification
ORDER BY date, classification;
