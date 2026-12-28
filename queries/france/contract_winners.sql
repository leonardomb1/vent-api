-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Who wins France's public contracts: companies by what they won in a line of
-- business and a department. Frameworks, whose figures are ceilings, and doubtful
-- amounts are counted as contracts but not added up. Data from decp.info.

-- The start of a product code (CPV): 45 building works, 72 software, 33 medical;
-- empty for all.
PARAM cpv STRING DEFAULT '72';
-- The buyer's department; empty for all France.
PARAM department STRING DEFAULT '';
-- The first year.
PARAM from_year INT DEFAULT 2025;
-- How many companies to answer.
PARAM n INT DEFAULT 25;

SELECT mode(winner) AS winner, winner_siren, mode(winner_size) AS size_class, count(DISTINCT contract_id) AS contracts, count(DISTINCT buyer_siret) AS buyers, sum(CASE WHEN summable THEN share_eur END) AS amount_eur, max(signed) AS last_win
FROM 's3://vent-data/serve/france_public_contracts.parquet'
WHERE winner_siren IS NOT NULL AND signed >= make_date($from_year, 1, 1) AND ($cpv = '' OR cpv LIKE $cpv || '%') AND ($department = '' OR buyer_department = upper($department))
GROUP BY winner_siren
ORDER BY amount_eur DESC NULLS LAST
LIMIT $n;
