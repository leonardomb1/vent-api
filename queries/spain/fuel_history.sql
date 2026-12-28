-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What diesel and petrol cost in Spain on the 15th of each month since 2015, in a
-- province or on average: euros a litre, taxes included. Source: Ministerio para la
-- Transición Ecológica y el Reto Demográfico.

-- A province, as MADRID; empty for all Spain.
PARAM province STRING DEFAULT '';
-- How many months to answer, newest first.
PARAM n INT DEFAULT 24;

SELECT date, sum(CASE WHEN fuel = 'diesel' THEN eur * stations END) / sum(CASE WHEN fuel = 'diesel' THEN stations END) AS diesel, sum(CASE WHEN fuel = 'petrol 95' THEN eur * stations END) / sum(CASE WHEN fuel = 'petrol 95' THEN stations END) AS petrol_95,
       sum(CASE WHEN fuel = 'petrol 98' THEN eur * stations END) / sum(CASE WHEN fuel = 'petrol 98' THEN stations END) AS petrol_98, sum(CASE WHEN fuel = 'LPG' THEN eur * stations END) / sum(CASE WHEN fuel = 'LPG' THEN stations END) AS lpg, sum(CASE WHEN fuel = 'diesel' THEN stations END) AS stations
FROM 's3://vent-data/serve/spain_fuel_history.parquet'
WHERE $province = '' OR province LIKE upper($province) || '%'
GROUP BY date
ORDER BY date DESC
LIMIT $n;
