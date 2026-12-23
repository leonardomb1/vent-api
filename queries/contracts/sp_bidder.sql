-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- How a company does in the tenders of São Paulo state's cities, by year and city:
-- tenders and lots it bid for and won, all its branches added up. Your own record,
-- or a competitor's. All cities but the capital, 2018 to 2025. Data from the state
-- audit court (TCE-SP).

-- Any of the company's CNPJs, or its first 8 characters.
PARAM cnpj STRING;
-- From this year on.
PARAM since INT DEFAULT 2023;
-- How many rows to answer.
PARAM n INT DEFAULT 100;

SELECT year, municipality_id, municipality, max(bidder) AS bidder, sum(tenders) AS tenders, sum(tenders_won) AS tenders_won, sum(lots) AS lots, sum(lots_won) AS lots_won,
       CAST(round(100.0 * sum(lots_won) / sum(lots), 1) AS DOUBLE) AS lots_won_pct
FROM 's3://vent-data/serve/sp_bidders.parquet'
WHERE bidder_id >= substr(translate(upper($cnpj), './- ', ''), 1, 8) AND bidder_id < substr(translate(upper($cnpj), './- ', ''), 1, 8) || '~' AND length(bidder_id) = 14 AND year >= $since
GROUP BY year, municipality_id, municipality
ORDER BY year DESC, tenders DESC, municipality
LIMIT $n;
