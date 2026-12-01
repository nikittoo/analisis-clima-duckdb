-- Promedio mensual de temperaturas (todas las estaciones juntas).
SELECT
    strftime(fecha, '%Y-%m')           AS mes, -- Formato de fecha: año-mes
    COUNT(*)                           AS observaciones,
    COUNT(DISTINCT estacion)           AS estaciones,
    ROUND(AVG(tmax), 1)                AS tmax_promedio, -- el round es para redondear a 1 decimal
    ROUND(AVG(tmin), 1)                AS tmin_promedio,
    ROUND(AVG((tmax + tmin) / 2), 1)   AS tmedia_promedio
FROM lecturas_limpias
GROUP BY mes
ORDER BY mes;