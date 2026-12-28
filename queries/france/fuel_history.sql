-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What each fuel cost in France month by month since 2007, in a department or all of
-- them: each station's month weighs the same. Euros a litre. Data from the Ministry
-- of the Economy (Licence Ouverte).

-- A department's number, as 75; empty for all France.
PARAM department STRING DEFAULT '';
-- How many months to answer, newest first.
PARAM n INT DEFAULT 24;

SELECT month, sum(CASE WHEN fuel = 'Gazole' THEN eur_litre * stations END) / sum(CASE WHEN fuel = 'Gazole' THEN stations END) AS diesel,
       sum(CASE WHEN fuel = 'E10' THEN eur_litre * stations END) / sum(CASE WHEN fuel = 'E10' THEN stations END) AS e10, sum(CASE WHEN fuel = 'SP95' THEN eur_litre * stations END) / sum(CASE WHEN fuel = 'SP95' THEN stations END) AS sp95,
       sum(CASE WHEN fuel = 'SP98' THEN eur_litre * stations END) / sum(CASE WHEN fuel = 'SP98' THEN stations END) AS sp98, sum(CASE WHEN fuel = 'E85' THEN eur_litre * stations END) / sum(CASE WHEN fuel = 'E85' THEN stations END) AS e85
FROM 's3://vent-data/serve/france_fuel_history.parquet'
WHERE $department = '' OR department = upper($department)
GROUP BY month
ORDER BY month DESC
LIMIT $n;
