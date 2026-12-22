-- @http returns=json,ndjson,csv,tsv,arrow,parquet,xlsx
-- Home and real-estate loans outstanding in a Brazilian city, month by month
-- since 2010, as the branches there report them to the Central Bank (ESTBAN),
-- with all loans, savings deposits and how many banks hold home loans. In reais,
-- not adjusted for inflation. A loan counts where its branch is, or at
-- the bank's head office (Osasco holds Bradesco's).

-- The city's IBGE code, 7 digits, as property/cities gives it; 0 for the state.
PARAM city INT DEFAULT 0;
-- The state, as its two letters, when no city is given.
PARAM uf STRING DEFAULT 'SP';
-- How many months, from the newest there is.
PARAM months INT DEFAULT 60;

SELECT month, sum(housing_loans_brl) AS housing_loans_brl, sum(loans_brl) AS loans_brl, sum(savings_brl) AS savings_brl,
       count(DISTINCT CASE WHEN housing_loans_brl > 0 THEN bank_cnpj END) AS banks_lending
FROM 's3://vent-data/serve/estban_real_estate.parquet'
WHERE month >= current_date - INTERVAL ($months + 6) MONTH
  AND (($city > 0 AND municipality_id = $city) OR ($city = 0 AND uf = upper($uf)))
GROUP BY month
ORDER BY month DESC
LIMIT $months;
