-- Extremos de Rafaela contra los extremos del pais, mes a mes.
-- "Pais" = la maxima mas alta y la minima mas baja entre TODAS las estaciones del mes.
-- Si hay empate, se informa el dia mas reciente y, luego, la estacion por orden alfabetico.
-- Para analizar otra ciudad, cambiar el nombre de la estacion en el ultimo bloque.
WITH ranking AS (
    SELECT
        strftime(fecha, '%Y-%m') AS mes,
        fecha,
        estacion,
        tmax,
        tmin,
        ROW_NUMBER() OVER (PARTITION BY strftime(fecha, '%Y-%m')
                           ORDER BY tmax DESC NULLS LAST, fecha DESC, estacion) AS pos_max,
        ROW_NUMBER() OVER (PARTITION BY strftime(fecha, '%Y-%m')
                           ORDER BY tmin ASC NULLS LAST, fecha DESC, estacion)  AS pos_min
    FROM lecturas_limpias
),
pais AS (
    SELECT
        mes,
        MAX(tmax)     FILTER (WHERE pos_max = 1)  AS pais_tmax_maxima,
        MAX(estacion) FILTER (WHERE pos_max = 1)  AS estacion_tmax_maxima,
        MIN(tmin)     FILTER (WHERE pos_min = 1)  AS pais_tmin_minima,
        MAX(estacion) FILTER (WHERE pos_min = 1)  AS estacion_tmin_minima
    FROM ranking
    GROUP BY mes
),
rafaela AS (
    SELECT
        strftime(fecha, '%Y-%m')  AS mes,
        MAX(tmax)                 AS rafaela_tmax_maxima,
        MIN(tmin)                 AS rafaela_tmin_minima
    FROM lecturas_limpias
    WHERE estacion = 'RAFAELA AERO'
    GROUP BY mes
)
SELECT
    p.mes,
    r.rafaela_tmax_maxima,
    p.pais_tmax_maxima,
    p.estacion_tmax_maxima,
    r.rafaela_tmin_minima,
    p.pais_tmin_minima,
    p.estacion_tmin_minima
FROM pais p
LEFT JOIN rafaela r USING (mes)
ORDER BY p.mes;