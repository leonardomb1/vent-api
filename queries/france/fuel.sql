-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The cheapest stations for a fuel in a French town or department now, by the
-- prices they report to the State; those not updated for ten days are left out. The
-- source names no brand. Data from the Ministry of the Economy (Licence Ouverte).

-- Gazole (diesel), E10, SP95, SP98, E85 or GPLc.
PARAM fuel STRING DEFAULT 'Gazole';
-- A department's number, as 75 or 13; empty for all France.
PARAM department STRING DEFAULT '13';
-- A town's name; empty for all.
PARAM city STRING DEFAULT '';
-- How many stations to answer.
PARAM n INT DEFAULT 20;

SELECT eur_litre, address, city, postal_code, motorway, open_24h, updated, latitude, longitude
FROM 's3://vent-data/serve/france_fuel_prices.parquet'
WHERE lower(fuel) = lower($fuel) AND ($department = '' OR department = upper($department)) AND ($city = '' OR lower(city) LIKE lower($city) || '%') AND updated >= now() - INTERVAL 10 DAY
ORDER BY eur_litre, updated DESC
LIMIT $n;
