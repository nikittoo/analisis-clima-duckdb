-- Extremos de temperatura por estacion durante el periodo del archivo.
-- Si dos dias empatan en el extremo, se informa el mas reciente.
WITH ranking AS (
    SELECT
        estacion,
        fecha,
        tmax,
        tmin,
        ROW_NUMBER() OVER (PARTITION BY estacion
                           ORDER BY tmax DESC NULLS LAST, fecha DESC) AS pos_max, --funcion "ventana" para ranking de maximos y pone un 1 al dia mas caaluroso
        ROW_NUMBER() OVER (PARTITION BY estacion
                           ORDER BY tmin ASC NULLS LAST, fecha DESC)  AS pos_min --Funcion "ventana" 
    FROM lecturas_limpias
)
SELECT
    estacion,
    MAX(tmax)  FILTER (WHERE pos_max = 1)                       AS tmax_maxima,
    MAX(fecha) FILTER (WHERE pos_max = 1 AND tmax IS NOT NULL)  AS fecha_tmax_maxima,
    MIN(tmin)  FILTER (WHERE pos_min = 1)                       AS tmin_minima,
    MAX(fecha) FILTER (WHERE pos_min = 1 AND tmin IS NOT NULL)  AS fecha_tmin_minima
FROM ranking
GROUP BY estacion
ORDER BY tmax_maxima DESC NULLS LAST, estacion;

