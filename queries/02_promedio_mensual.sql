-- Vista "lecturas_limpias": datos listos para analizar. -- Reglas: ver README (seccion "Decisiones de limpieza").
CREATE OR REPLACE VIEW lecturas_limpias AS
SELECT fecha, tmax, tmin, estacion
FROM lecturas
WHERE (tmax IS NOT NULL OR tmin IS NOT NULL)          -- descartar filas sin ninguna temperatura
  AND COALESCE(tmax >= tmin, TRUE)                    -- la maxima no puede ser menor que la minima 
  -- Alternativa con el motor que yo uso: tmax IS NOT DISTINCT FROM tmin
  AND COALESCE(tmax BETWEEN -60 AND 60, TRUE)         -- descartar valores imposibles
  -- Alternativa PostgreSql: tmax IS NULL OR tmax BETWEEN -60 AND 60
  AND COALESCE(tmin BETWEEN -60 AND 60, TRUE)
  -- tmin IS NULL OR tmin BETWEEN -60 AND 60
QUALIFY ROW_NUMBER() OVER (                           -- una sola fila por estacion y dia
    PARTITION BY fecha, estacion 
    ORDER BY tmax DESC NULLS LAST, 
    tmin DESC NULLS LAST
) = 1;

--La ultima parte podria sustituirse por algo asi;
/*  SELECT DISTINCT ON (fecha, estacion)
    FROM tu_tabla
    ORDER BY 
    fecha, 
    estacion, 
    tmax DESC NULLS LAST, 
    tmin DESC NULLS LAST; 
*/

