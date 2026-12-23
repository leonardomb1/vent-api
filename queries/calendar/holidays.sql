-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Brazil's holidays from a day on, with how many days away each is: `national` ones, for
-- all, and `optional` ones (ponto facultativo, as Carnival and Corpus Christi), which bind
-- the federal civil service alone. Worked out from federal law, 2003 to 2060. States and
-- cities have others of their own.

-- From this day on; '' for today.
PARAM since STRING DEFAULT '';
-- How many days ahead.
PARAM days INT DEFAULT 365;
-- true to leave the optional days out.
PARAM national_only BOOL DEFAULT false;

WITH d AS (SELECT coalesce(try_cast(nullif($since, '') AS DATE), current_date) AS since FROM RANGE(1))
SELECT h.date, h.name, h.type, CAST(h.date - current_date AS INT) AS days_away, h.law
FROM 's3://vent-data/serve/holidays.parquet' h CROSS JOIN d
WHERE h.date >= d.since AND h.date < d.since + INTERVAL ($days) DAY AND (NOT $national_only OR h.type = 'national')
ORDER BY h.date;
