-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- What homes rent for in a Brazilian state, year by year (IBGE's household
-- survey): the middle rent, the range the middle half pay, the average, how many
-- homes that is and how many answers it rests on; under 30 answers is a rough
-- guide. Rents being paid, old contracts included, so new ones usually cost
-- more; without condominium fees or IPTU. The survey cannot tell one city from
-- another.

-- The state, as its two letters.
PARAM uf STRING DEFAULT 'SP';
-- all, capital, rest of the metropolitan region, or rest of the state.
PARAM area STRING DEFAULT 'all';
-- all, house, flat or rooming house.
PARAM home_type STRING DEFAULT 'all';
-- all, 1, 2 or '3 or more'.
PARAM bedrooms STRING DEFAULT 'all';

SELECT year, low_quarter_brl, median_brl, high_quarter_brl, mean_brl, homes, answers
FROM 's3://vent-data/serve/rents.parquet'
WHERE uf = upper($uf) AND area = lower($area) AND home_type = lower($home_type) AND bedrooms = lower($bedrooms)
ORDER BY year DESC;
