-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Public contracts in France, the small ones too, by words in what was bought, by
-- buyer or by winner, newest first. A framework's amount is a ceiling and a doubtful
-- one is a likely slip. Data from the buyers' declarations, gathered by decp.info
-- (Licence Ouverte).

-- Words in the title, in French; empty for any.
PARAM q STRING DEFAULT 'logiciel';
-- Words in the buyer's name; empty for any.
PARAM buyer STRING DEFAULT '';
-- The winner's SIREN; 0 for any.
PARAM winner_siren BIGINT DEFAULT 0;
-- The buyer's department; empty for all.
PARAM department STRING DEFAULT '';
-- Only those worth at least this many euros.
PARAM min_eur DOUBLE DEFAULT 0;
-- How many to answer.
PARAM n INT DEFAULT 25;

SELECT signed, buyer, buyer_commune, title, cpv, winner, winner_siren, share_eur, framework, doubtful, months, bids, contract_id
FROM 's3://vent-data/serve/france_public_contracts.parquet'
WHERE ($department = '' OR buyer_department = upper($department)) AND ($winner_siren = 0 OR winner_siren = $winner_siren) AND ($q = '' OR lower(title) LIKE '%' || replace(lower(trim($q)), ' ', '%') || '%')
  AND ($buyer = '' OR lower(buyer) LIKE '%' || replace(lower(trim($buyer)), ' ', '%') || '%') AND ($min_eur <= 0 OR share_eur >= $min_eur)
ORDER BY signed DESC NULLS LAST, contract_id
LIMIT $n;
