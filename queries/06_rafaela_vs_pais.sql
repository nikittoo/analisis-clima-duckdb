-- Rafaela contra el resto de las estaciones, mes a mes.
-- Para analizar otra ciudad, cambiar el nombre de la estacion en las 4 apariciones.
WITH mensual AS (
    SELECT
        strftime(fecha, '%Y-%m')                              AS mes,
        AVG(tmax) FILTER (WHERE estacion =  'RAFAELA AERO')   AS rafaela_tmax,
        AVG(tmax) FILTER (WHERE estacion <> 'RAFAELA AERO')   AS resto_tmax,
        AVG(tmin) FILTER (WHERE estacion =  'RAFAELA AERO')   AS rafaela_tmin,
        AVG(tmin) FILTER (WHERE estacion <> 'RAFAELA AERO')   AS resto_tmin
    FROM lecturas_limpias
    GROUP BY mes
)
SELECT
    mes,
    ROUND(rafaela_tmax, 1)                AS rafaela_tmax,
    ROUND(resto_tmax, 1)                  AS resto_tmax,
    ROUND(rafaela_tmax - resto_tmax, 1)   AS dif_tmax,
    ROUND(rafaela_tmin, 1)                AS rafaela_tmin,
    ROUND(resto_tmin, 1)                  AS resto_tmin,
    ROUND(rafaela_tmin - resto_tmin, 1)   AS dif_tmin
FROM mensual
ORDER BY mes;