-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Finds indicators of the world's countries by words in their name or subject:
-- economy, people, health, schools, energy, environment; some 1,500. Use
-- indicator_id with world/indicator. Data from the World Bank (CC BY 4.0).

-- Words in the name or topic, in English, in order.
PARAM q STRING DEFAULT 'gdp per capita';
-- How many to answer.
PARAM n INT DEFAULT 20;

SELECT indicator_id, name, topic, substr(definition, 1, 300) AS definition, source
FROM 's3://vent-data/serve/wdi_series.parquet'
WHERE lower(name || ' ' || COALESCE(topic, '')) LIKE '%' || replace(lower(trim($q)), ' ', '%') || '%'
ORDER BY length(name)
LIMIT $n;
