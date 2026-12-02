-- Dias con temperatura maxima de 35 C o mas, por estacion.
-- Solo aparecen las estaciones que tuvieron al menos un dia asi.
SELECT
    estacion,
    COUNT(*) FILTER (WHERE tmax >= 35)                                      AS dias_35_o_mas,
    COUNT(tmax)                                                             AS dias_con_dato,
    ROUND(100.0 * COUNT(*) FILTER (WHERE tmax >= 35) / COUNT(tmax), 1)      AS porcentaje_de_dias
FROM lecturas_limpias
GROUP BY estacion
HAVING COUNT(*) FILTER (WHERE tmax >= 35) > 0
ORDER BY dias_35_o_mas DESC, estacion;