-- WMO weather interpretation codes, as Open-Meteo reports them, in words.
-- A module: not an endpoint (its folder starts with `_`).

EXPORT FUNCTION weather_text(code INT) AS (
  CASE
    WHEN code = 0 THEN 'clear sky'
    WHEN code IN (1, 2) THEN 'partly cloudy'
    WHEN code = 3 THEN 'overcast'
    WHEN code IN (45, 48) THEN 'fog'
    WHEN code IN (51, 53, 55, 56, 57) THEN 'drizzle'
    WHEN code IN (61, 63, 65, 66, 67) THEN 'rain'
    WHEN code IN (71, 73, 75, 77) THEN 'snow'
    WHEN code IN (80, 81, 82) THEN 'rain showers'
    WHEN code IN (85, 86) THEN 'snow showers'
    WHEN code IN (95, 96, 99) THEN 'thunderstorm'
    ELSE 'unknown'
  END
);
