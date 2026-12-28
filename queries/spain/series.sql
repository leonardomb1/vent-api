-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- One series of Spain's statistics institute over time, in Spain, a region, a
-- province or a municipality. Find the dataset and the series with
-- spain/find_series. Made from data of INE, www.ine.es (CC BY 4.0).

-- The dataset's number.
PARAM dataset STRING DEFAULT '6150';
-- The series, in INE's words.
PARAM series STRING DEFAULT 'Viviendas: Total';
-- The place, as INE writes it: España, Cataluña, Málaga, Palma; the start will do.
PARAM place STRING DEFAULT 'España';
-- How many figures to answer, newest first.
PARAM n INT DEFAULT 36;

SELECT period, date, place, level, value
FROM 's3://vent-data/serve/spain_data.parquet'
WHERE dataset = $dataset AND series = $series AND lower(place) LIKE lower($place) || '%'
ORDER BY date DESC, place
LIMIT $n;
