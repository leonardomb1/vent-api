-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What a square metre costs to build in a Brazilian state, month by month, in
-- reais, with its materials and labour, and the change in twelve months (IBGE,
-- SINAPI).

-- The state's name, accents aside, such as Sao Paulo; Brasil for the country.
PARAM state STRING DEFAULT 'São Paulo';
-- How many months back.
PARAM months INT DEFAULT 24;

WITH s AS (
  SELECT month, state, cost_m2_brl, materials_m2_brl, labour_m2_brl,
         lag(cost_m2_brl, 12) OVER (ORDER BY month) AS year_ago
  FROM 's3://vent-data/serve/sinapi.parquet'
  WHERE lower(strip_accents(state)) = lower(strip_accents($state))
)
SELECT month, state, cost_m2_brl, materials_m2_brl, labour_m2_brl,
       round(100.0 * (cost_m2_brl - year_ago) / year_ago, 2) AS change_12m_pct
FROM s
WHERE month >= current_date - INTERVAL ($months + 1) MONTH
ORDER BY month DESC;
