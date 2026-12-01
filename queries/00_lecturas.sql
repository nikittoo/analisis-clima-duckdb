-- Vista "lecturas": lee el archivo del SMN directamente (ancho fijo) y lo deja como tabla.
-- El path del archivo lo define Python con: SET VARIABLE archivo = '...'
-- Se quitan los espacios iniciales de cada linea (segun la version del archivo pueden
-- variar) y se descartan encabezados y lineas vacias: solo quedan las que empiezan con un digito.
CREATE OR REPLACE VIEW lecturas AS
WITH crudo AS (
    SELECT ltrim(linea) AS linea -- quita los espacios iniciales de cada linea
    FROM read_csv(
        getvariable('archivo'),
        header   = false,
        columns  = {'linea': 'VARCHAR'},
        delim    = '\x01',
        quote    = '',
        encoding = 'latin-1'
    )
)
SELECT
    CAST(strptime(substr(linea, 1, 8), '%d%m%Y') AS DATE)       AS fecha, -- En la linea tanto, desde el caracter 1 cuenta 8 caracteres, y extrae de ahi la fechaE
    TRY_CAST(NULLIF(trim(substr(linea, 9, 6)), '') AS DOUBLE)   AS tmax, -- En la linea tanto, desde el caracter 9 cuenta 6 caracteres, y extrae de ahi la temperatura maxima
    TRY_CAST(NULLIF(trim(substr(linea, 15, 6)), '') AS DOUBLE)  AS tmin, -- En la linea tanto, desde el caracter 15 cuenta 6 caracteres, y extrae de ahi la temperatura minima
    trim(substr(linea, 21))                                     AS estacion -- En la linea tanto, desde el caracter 21 hasta el final de la linea, y extrae de ahi el nombre de la estacion
FROM crudo
WHERE regexp_matches(linea, '^[0-9]'); -- descarta lo que no sea dato

