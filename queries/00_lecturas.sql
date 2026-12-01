CREATE OR REPLACE VIEW lecturas AS
WITH crudo AS (
    SELECT linea
    FROM read_csv(
        getvariable('archivo'),
        header   = false,
        skip     = 3, -- salta las tres primeras lineas que son el encabezado del archivo
        columns  = {'linea': 'VARCHAR'},
        delim    = '\x01',
        quote    = '',
        encoding = 'latin-1'
    )
)
SELECT
    CAST(strptime(substr(linea, 2, 8), '%d%m%Y') AS DATE)       AS fecha, -- En la linea tanto, desde el caracter 2 cuenta 8 caracteres, y extrae de ahi la fechaE
    TRY_CAST(NULLIF(trim(substr(linea, 11, 6)), '') AS DOUBLE)  AS tmax, -- En la linea tanto, desde el caracter 11 cuenta 6 caracteres, y extrae de ahi la temperatura maxima
    TRY_CAST(NULLIF(trim(substr(linea, 17, 6)), '') AS DOUBLE)  AS tmin, -- En la linea tanto, desde el caracter 17 cuenta 6 caracteres, y extrae de ahi la temperatura minima
    trim(substr(linea, 23))                                     AS estacion -- saca los espacios en blanco de la estacion y extrae desde el caracter 23 hasta el final de la linea
FROM crudo
WHERE length(trim(linea)) > 0;

