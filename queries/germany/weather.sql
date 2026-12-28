-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- The weather of Germany or one of its states month by month, beside what the month
-- was like from 1991 to 2020: mean temperature, rain and hours of sun. Since 1881;
-- sun since 1951. Data from the Deutscher Wetterdienst (CC BY 4.0).

-- Germany, or a state as Bayern or Nordrhein-Westfalen. Berlin is with Brandenburg,
-- Hamburg and Bremen with Niedersachsen: part of a name will do.
PARAM state STRING DEFAULT 'Germany';
-- A month's number, to see that month of each year; 0 for every month.
PARAM month INT DEFAULT 0;
-- How many months to answer, newest first.
PARAM n INT DEFAULT 24;

SELECT state, month, temperature_c, temperature_c - usual_temperature_c AS warmer_by_c, rain_mm, rain_mm * 100 / usual_rain_mm AS rain_pct_of_usual, sun_hours, sun_hours * 100 / usual_sun_hours AS sun_pct_of_usual
FROM 's3://vent-data/serve/germany_weather.parquet'
WHERE lower(state) LIKE '%' || lower($state) || '%' AND ($month = 0 OR month(month) = $month)
ORDER BY month DESC, state
LIMIT $n;
