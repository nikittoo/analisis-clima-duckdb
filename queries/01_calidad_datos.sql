-- Diagnostico de calidad sobre los datos crudos (vista "lecturas").
SELECT
    COUNT(*)                                                                             AS filas_totales,
    COUNT(DISTINCT estacion)                                                             AS estaciones, -- Distintas estaciones METEOROLOGICAS QUE BRINDAN CLIMA
    MIN(fecha)                                                                           AS fecha_desde, 
    MAX(fecha)                                                                           AS fecha_hasta, 
    COUNT(*) FILTER (WHERE tmax IS NULL)                                                 AS sin_tmax,
    COUNT(*) FILTER (WHERE tmin IS NULL)                                                 AS sin_tmin,
    COUNT(*) FILTER (WHERE tmax IS NULL AND tmin IS NULL)                                AS sin_ambas,
    ROUND(100.0 * COUNT(*) FILTER (WHERE tmax IS NULL OR tmin IS NULL) / COUNT(*), 2)    AS porcentaje_con_algun_nulo, --Porcentaje de filas con UN solo valor faltante
    COUNT(*) FILTER (WHERE tmax < tmin)                                                  AS tmax_menor_que_tmin,
    COUNT(*) FILTER (WHERE tmax NOT BETWEEN -60 AND 60 OR tmin NOT BETWEEN -60 AND 60)   AS fuera_de_rango,
    COUNT(*) - COUNT(DISTINCT (fecha, estacion))                                         AS filas_duplicadas
FROM lecturas;
