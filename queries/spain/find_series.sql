-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds the series of Spain's statistics institute kept here: consumer and house
-- prices, homes sold, rents, tourist flats, people, work, companies, hotels,
-- tourists, pay, mortgages and incomes, and how fine each goes. The series are named
-- in INE's Spanish. Use the dataset and series with spain/series and spain/compare.
-- Made from data of INE, www.ine.es (CC BY 4.0).

-- Words of the title in English or of the series in Spanish; empty for all.
PARAM q STRING DEFAULT 'homes sold';
-- How many series to answer.
PARAM n INT DEFAULT 50;

SELECT dataset, title, series, levels, places, first_period, last_period
FROM 's3://vent-data/serve/spain_series.parquet'
WHERE lower(title || ' ' || series) LIKE '%' || replace(lower(trim($q)), ' ', '%') || '%'
ORDER BY dataset, series
LIMIT $n;
