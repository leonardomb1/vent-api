-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- US soybeans, corn or wheat sold abroad, week by week since 1999, to all countries or
-- one: shipped in the week and in the season, sold but not yet shipped, and net new
-- sales. Sales show what a buyer will receive weeks before it does. USDA, on Thursdays.

-- soybeans, corn or wheat.
PARAM grain STRING DEFAULT 'soybeans';
-- Words in the buying country's name, as CHINA or MEXICO; empty for all.
PARAM country STRING DEFAULT '';
-- How many of the latest weeks.
PARAM weeks INT DEFAULT 26;

SELECT week_ending, season, sum(shipped_week_t) AS shipped_week_t, sum(net_sales_week_t) AS net_sales_week_t, sum(shipped_season_t) AS shipped_season_t,
       sum(sold_not_shipped_t) AS sold_not_shipped_t, sum(committed_season_t) AS committed_season_t, sum(next_season_sold_t) AS next_season_sold_t, max(season_turn) AS season_turn
FROM 's3://vent-data/serve/us_grain_sales.parquet'
WHERE commodity = upper(substr($grain, 1, 1)) || lower(substr($grain, 2)) AND week_ending >= current_date - INTERVAL ($weeks * 7 + 13) DAY AND ($country = '' OR country LIKE '%' || upper($country) || '%')
GROUP BY week_ending, season
ORDER BY week_ending DESC, season DESC
LIMIT $weeks;
