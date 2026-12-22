-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Inflation month by month: IPCA in the month and over 12 months, and IGP-M in
-- the month. Data from the Banco Central (IBGE and FGV series).

-- How many months back.
PARAM months INT DEFAULT 24;

SELECT date AS month,
       max(CASE WHEN code = 433 THEN value END) AS ipca_month_pct,
       max(CASE WHEN code = 13522 THEN value END) AS ipca_12m_pct,
       max(CASE WHEN code = 189 THEN value END) AS igpm_month_pct
FROM 's3://vent-data/serve/bcb_sgs.parquet'
WHERE code IN (433, 13522, 189) AND date >= current_date - INTERVAL ($months) MONTH
GROUP BY date
ORDER BY date;
