-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What homes sell for in France, year by year: the median price of a square metre
-- of a flat or a house and the middle half of sales, in a commune, a department or
-- all France. Counts sales of one home alone. Alsace and Moselle are not in the
-- source. Data from the tax office (DVF, Licence Ouverte), updated twice a year.

-- A commune's name, as Bordeaux; empty for the whole department.
PARAM commune STRING DEFAULT 'Bordeaux';
-- A department's number, as 33 or 75; empty for all France.
PARAM department STRING DEFAULT '33';
-- flat or house.
PARAM what STRING DEFAULT 'flat';

SELECT year(date) AS year, count(*) AS sales, median(eur_m2) AS median_eur_m2, percentile_cont(0.25) WITHIN GROUP (ORDER BY eur_m2) AS low_eur_m2, percentile_cont(0.75) WITHIN GROUP (ORDER BY eur_m2) AS high_eur_m2, median(eur) AS median_price_eur, median(home_m2) AS median_m2
FROM 's3://vent-data/serve/france_property_sales/'
WHERE eur_m2 IS NOT NULL AND what = lower($what) AND ($department = '' OR department = upper($department)) AND ($commune = '' OR lower(commune) = lower($commune))
GROUP BY year(date)
ORDER BY year DESC;
