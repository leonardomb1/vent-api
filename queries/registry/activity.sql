-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- How many businesses of each activity a Brazilian city has: active ones, and
-- those opened and closed over the last 12 months, sole traders apart from
-- companies, most active first. From the Receita Federal's registry, monthly.

-- The city's IBGE code, 7 digits (cities/search finds it), such as 3550308 for São Paulo.
PARAM municipality_id INT;
-- Words in the activity's name, in Portuguese, such as padaria or restaurantes; '' for any.
PARAM activity STRING DEFAULT '';
-- company, sole trader, or any.
PARAM kind STRING DEFAULT 'any';
-- How many rows to answer.
PARAM n INT DEFAULT 30;

SELECT municipality, uf, activity_code, activity, kind, active, opened_12m, closed_12m, as_of
FROM 's3://vent-data/serve/cnpj_activity.parquet'
WHERE municipality_id = $municipality_id AND ($kind = 'any' OR kind = $kind)
  AND ($activity = '' OR upper(strip_accents(activity)) LIKE '%' || upper(strip_accents($activity)) || '%')
ORDER BY active DESC, activity_code
LIMIT $n;
