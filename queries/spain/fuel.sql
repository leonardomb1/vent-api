-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The cheapest stations for a fuel in a Spanish province or town now, with their
-- brand, from the prices they must give the ministry. Euros a litre, taxes included
-- (CNG by the kilo). Source: Ministerio para la Transición Ecológica y el Reto
-- Demográfico; listed_at is when it made the list.

-- diesel, diesel premium, petrol 95, petrol 95 E10, petrol 98, farm diesel, LPG,
-- CNG, renewable diesel or AdBlue.
PARAM fuel STRING DEFAULT 'petrol 95';
-- A province, as MADRID or BARCELONA; empty for all.
PARAM province STRING DEFAULT 'MADRID';
-- A town; empty for all.
PARAM municipality STRING DEFAULT '';
-- How many stations to answer.
PARAM n INT DEFAULT 20;

SELECT eur, brand, address, municipality, province, postal_code, hours, latitude, longitude, listed_at
FROM 's3://vent-data/serve/spain_fuel_prices.parquet'
WHERE lower(fuel) = lower($fuel) AND open_to_all AND ($province = '' OR province LIKE upper($province) || '%') AND ($municipality = '' OR lower(municipality) LIKE lower($municipality) || '%')
ORDER BY eur, brand
LIMIT $n;
