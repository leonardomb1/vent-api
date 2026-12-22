-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Brazil's economy today: the latest value of each headline series (Selic
-- target, CDI, dollar, euro, pound, inflation, unemployment, activity), with the
-- day it is for. The three currencies are always of one same day, the last with
-- every closing rate out; the other series each have their own. Data from the
-- Banco Central (SGS and PTAX).

WITH closing AS (
  SELECT date, sell_brl,
         CASE currency WHEN 'USD' THEN 1 WHEN 'EUR' THEN 21619 ELSE 21623 END AS code
  FROM 's3://vent-data/serve/ptax.parquet'
  WHERE bulletin = 'Fechamento' AND currency IN ('USD', 'EUR', 'GBP') AND date >= current_date - INTERVAL 30 DAY
), day AS (
  SELECT max(date) AS date
  FROM (SELECT date, count(DISTINCT code) AS n FROM closing GROUP BY date) c
  WHERE n = 3
), latest AS (
  SELECT code, value, date, row_number() OVER (PARTITION BY code ORDER BY date DESC) AS rn
  FROM 's3://vent-data/serve/bcb_sgs.parquet'
  WHERE date <= current_date AND code IN (432, 4389, 433, 13522, 189, 24369, 24364)
), headline AS (
  SELECT code, CAST(value AS DECIMAL(20, 7)) AS value, date FROM latest WHERE rn = 1
  UNION ALL
  SELECT c.code, CAST(c.sell_brl AS DECIMAL(20, 7)) AS value, c.date FROM closing c JOIN day ON day.date = c.date
)
SELECT s.topic, s.name, h.value, s.unit, h.date AS as_of
FROM headline h
JOIN 's3://vent-data/serve/bcb_series.parquet' s ON s.code = h.code
ORDER BY s.topic, s.name;
