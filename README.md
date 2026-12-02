# Análisis de temperaturas del SMN con DuckDB y SQL

Análisis de un año de temperaturas máximas y mínimas diarias de las estaciones del Servicio Meteorológico Nacional (SMN) de Argentina. Las consultas se hacen **directamente sobre el archivo de texto** con DuckDB, sin cargar los datos en una base de datos tradicional ni usar Pandas.

## Qué demuestra este proyecto

- **DuckDB como motor embebido:** corre en memoria (`:memory:`); no se crea ningún archivo de base de datos.
- **Consulta directa sobre el archivo:** una vista de SQL lee el archivo del SMN (texto de ancho fijo) con `read_csv`, sin importarlo.
- **Limpieza de nulos y calidad de datos** con SQL.
- **Consultas analíticas:** promedios mensuales, extremos por estación, conteos con filtros (`FILTER`, `HAVING`) y funciones de ventana.

## Fuente de los datos

Servicio Meteorológico Nacional (SMN), dataset de datos abiertos **"Registro de Temperatura (365 días)"**: temperaturas máximas y mínimas diarias del último año por estación. Según la política de datos abiertos del SMN, al publicar resultados hay que **citar al SMN como fuente**.

- Descarga: https://www.smn.gob.ar/descarga-de-datos o el catálogo del SMN en https://www.datos.gob.ar/dataset?organization=smn

Este repositorio **no incluye** el archivo anual (está en `.gitignore`). Sí incluye, como muestra, el archivo de un solo día (`data/sample/observaciones20261130.txt`, 117 estaciones) para poder probar el análisis sin descargar nada.

## Estructura

```text
analisis-clima-duckdb/
├── analisis_clima.py          # Ejecuta las consultas, mide tiempos y guarda resultados
├── queries/                   # Una consulta SQL por archivo
│   ├── 00_lecturas.sql                      # Vista que lee el archivo directamente
│   ├── 01_calidad_datos.sql                 # Diagnóstico: nulos, duplicados, valores raros
│   ├── 02_lecturas_limpias.sql              # Vista con las reglas de limpieza
│   ├── 03_promedio_mensual.sql              # Promedio mensual de temperaturas
│   ├── 04_maximo_historico_por_estacion.sql # Extremos por estación y su fecha
│   ├── 05_dias_calurosos.sql                # Días con 35 °C o más por estación
│   └── 06_rafaela_vs_pais.sql               # Extremos de Rafaela contra los del país, mes a mes
├── data/
│   ├── raw/                   # Acá va el archivo anual (ignorado por Git)
│   └── sample/                # Muestra de un día
├── results/                   # Resultados en CSV de la corrida con el archivo anual
├── requirements.txt
└── README.md
```

## Instalación

Requiere Python 3 y pip. En PowerShell, desde la carpeta del proyecto:

```powershell
python -m venv .venv
.venv\Scripts\activate
python -m pip install -r requirements.txt
```

| Comando | ¿Cuándo? |
|---|---|
| `python -m venv .venv` | Una sola vez (crea el entorno) |
| `.venv\Scripts\activate` | Cada vez que abrís una terminal nueva |
| `python -m pip install -r requirements.txt` | Una sola vez, o cuando cambian las dependencias |

La única dependencia es `duckdb`.

## Ejecución

Con la muestra de un día (incluida en el repo):

```powershell
python analisis_clima.py
```

Con el archivo anual (descargarlo, descomprimirlo si viene en `.zip` y guardarlo en `data/raw/`):

```powershell
python analisis_clima.py --input data/raw/registro_temperatura365d.txt
```

| Opción | Descripción | Por defecto |
|---|---|---|
| `--input` | Archivo del SMN (admite patrones como `data/raw/*.txt`) | `data/sample/observaciones20261130.txt` |
| `--results` | Carpeta de salida de los CSV | `results/` |

El script imprime cada resultado, guarda los CSV completos en `results/` y muestra los tiempos de respuesta.

## Sobre el formato del archivo

El archivo del SMN no es un CSV: es **texto de columnas de ancho fijo**, en codificación **Latin-1**, con encabezado y una línea de guiones. Los datos faltantes aparecen como espacios en blanco. Por eso `queries/00_lecturas.sql`:

1. Lee cada línea completa como una sola columna de texto (`read_csv` con `encoding = 'latin-1'`).
2. Quita los espacios iniciales y se queda solo con las líneas que empiezan con un dígito (descarta encabezados y líneas vacías).
3. Corta cada línea por posición (`substr`) y convierte fecha y temperaturas; los campos vacíos pasan a `NULL`.

## Decisiones de limpieza

| Caso | Decisión | Motivo |
|---|---|---|
| Falta una sola temperatura | Se conserva la fila | `AVG` y `MAX` ignoran los `NULL`; no se inventan datos |
| Faltan las dos temperaturas | Se descarta la fila | No aporta información |
| `TMAX` menor que `TMIN` | Se descarta | Dato incoherente |
| Temperatura fuera de −60 a 60 °C | Se descarta | Valor imposible |
| Mismo día y misma estación repetidos | Se conserva una sola fila | Evita contar dos veces |
| Valores faltantes | **No** se reemplazan por 0 ni por promedios | Un valor inventado distorsionaría los resultados |

## Consultas

| Archivo | Qué calcula |
|---|---|
| `01_calidad_datos.sql` | Filas, estaciones, rango de fechas, nulos, filas incoherentes y duplicados |
| `03_promedio_mensual.sql` | Promedio mensual de `TMAX`, `TMIN` y temperatura media |
| `04_maximo_historico_por_estacion.sql` | Máxima y mínima del período por estación, con su fecha (funciones de ventana) |
| `05_dias_calurosos.sql` | Cantidad y porcentaje de días con `TMAX` ≥ 35 °C por estación (`FILTER` y `HAVING`) |
| `06_rafaela_vs_pais.sql` | Máxima y mínima mensuales de Rafaela, contra la máxima más alta y la mínima más baja del país en el mes, con la estación que la registró |

## Resultados (archivo anual: 1/12/2025 al 30/11/2026)

### Calidad de los datos

| Métrica | Valor |
|---|---|
| Filas | 42.931 (118 estaciones) |
| Sin `TMAX` / sin `TMIN` / sin ninguna | 2.163 / 591 / 401 |
| Filas con algún dato faltante | 5,5 % |
| `TMAX` menor que `TMIN`, fuera de rango, duplicadas | 0 / 0 / 0 |
| Filas después de la limpieza | **42.530** (se descartaron las 401 sin ninguna temperatura) |

### Promedio mensual (todas las estaciones)

| Mes | Observaciones | `TMAX` prom. | `TMIN` prom. | Media |
|---|---|---|---|---|
| 2025-12 | 3.635 | 28,2 | 15,2 | 21,7 |
| 2026-01 | 3.599 | 28,8 | 15,7 | 22,2 |
| 2026-02 | 3.257 | 27,9 | 15,3 | 21,6 |
| 2026-03 | 3.639 | 25,5 | 14,0 | 19,8 |
| 2026-04 | 3.514 | 21,1 | 10,4 | 15,7 |
| 2026-05 | 3.614 | 16,6 | 4,6 | 10,6 |
| 2026-06 | 3.507 | 14,4 | 4,4 | 9,3 |
| 2026-07 | 3.615 | 14,2 | 4,1 | 9,1 |
| 2026-08 | 3.616 | 15,3 | 4,6 | 9,9 |
| 2026-09 | 3.487 | 18,7 | 5,8 | 12,1 |
| 2026-10 | 3.597 | 19,6 | 9,5 | 14,5 |
| 2026-11 | 3.450 | 25,9 | 13,2 | 19,5 |

### Estaciones con las máximas más altas del período

| Estación | `TMAX` máxima | Fecha |
|---|---|---|
| Rivadavia | 45,5 °C | 2026-11-13 |
| Las Lomitas | 44,0 °C | 2026-09-28 |
| Santiago del Estero Aero | 43,7 °C | 2026-11-13 |
| La Rioja Aero | 43,0 °C | 2026-11-13 |
| Oran Aero | 42,9 °C | 2026-11-12 |

### Días con 35 °C o más (primeras 5 estaciones)

| Estación | Días | Días con dato | % |
|---|---|---|---|
| Rivadavia | 121 | 365 | 33,2 |
| Las Lomitas | 94 | 365 | 25,8 |
| Oran Aero | 68 | 365 | 18,6 |
| Tartagal Aero | 65 | 363 | 17,9 |
| Santiago del Estero Aero | 62 | 365 | 17,0 |

### Rafaela contra los extremos del país

Cada mes se compara la máxima más alta de Rafaela con la máxima más alta registrada por cualquier estación del país (y lo mismo con las mínimas). "País" incluye a todas las estaciones.

**Máximas del mes (°C)**

| Mes | Rafaela | País | Estación del país |
|---|---|---|---|
| 2025-12 | 36,0 | 42,8 | Santiago del Estero Aero |
| 2026-01 | 37,0 | 42,5 | Rivadavia |
| 2026-02 | 37,5 | 44,5 | Rivadavia |
| 2026-03 | 35,5 | 40,5 | Presidencia Roque Saenz Peña Aero |
| 2026-04 | 34,2 | 39,5 | Rivadavia |
| 2026-05 | 31,0 | 37,0 | Tinogasta |
| 2026-06 | 25,5 | 31,5 | Rivadavia |
| 2026-07 | 30,5 | 39,0 | Tucuman Aero |
| 2026-08 | 26,0 | 37,5 | Rivadavia |
| 2026-09 | 31,5 | 44,5 | Rivadavia |
| 2026-10 | 31,5 | 41,8 | Las Lomitas |
| 2026-11 | 35,0 | 45,5 | Rivadavia |

**Mínimas del mes (°C)**

| Mes | Rafaela | País | Estación del país |
|---|---|---|---|
| 2025-12 | 13,6 | −12,3 | Base Belgrano II |
| 2026-01 | 11,6 | −9,2 | Base Belgrano II |
| 2026-02 | 13,0 | −15,8 | Base Belgrano II |
| 2026-03 | 8,5 | −23,6 | Base Belgrano II |
| 2026-04 | 2,7 | −25,6 | Base Belgrano II |
| 2026-05 | 1,0 | −32,9 | Base Belgrano II |
| 2026-06 | 0,0 | −29,0 | Base Belgrano II |
| 2026-07 | −2,1 | −38,1 | Base Belgrano II |
| 2026-08 | 0,3 | −41,3 | Base Belgrano II |
| 2026-09 | 2,5 | −43,2 | Base Belgrano II |
| 2026-10 | 5,5 | −31,3 | Base Belgrano II |
| 2026-11 | 7,0 | −19,2 | Base Belgrano II |

### Tiempos de respuesta

Cada consulta lee el archivo completo (la vista no copia datos), así que el tiempo incluye esa lectura. Medido en el equipo del autor con 42.931 filas:

| Consulta | Filas devueltas | Tiempo |
|---|---|---|
| `01_calidad_datos` | 1 | 69.5 ms |
| `03_promedio_mensual` | 12 | 142.9 ms |
| `04_maximo_historico_por_estacion` | 118 | 169.6 ms |
| `05_dias_calurosos` | 100 | 185.1 ms |
| `06_rafaela_vs_pais` | 12 | 180.8 ms |

Con un archivo de este tamaño los tiempos son de milisegundos, y no es una comparación contra otras herramientas. La ventaja de consultar directamente el archivo se nota más con volúmenes grandes.

## Hallazgos

- **Calor extremo entre el 12 y el 13 de noviembre de 2026** en el norte y centro del país: 7 de las 10 estaciones con las máximas más altas registraron su récord del período en esos dos días.
- **El día 7 de julio de 2026** fue el más frío del período en 8 de esas mismas 10 estaciones.
- **Rivadavia** tuvo 35 °C o más durante un tercio del año, y fue la estación con la máxima más alta del país en 7 de los 12 meses.
- **Rafaela** llegó a su máxima del período en febrero (37,5 °C). Su mes más frío fue julio, el único con una mínima bajo cero (−2,1 °C). Cada mes, su máxima quedó entre 5,0 °C (marzo) y 13,0 °C (septiembre) por debajo de la más alta del país.
- **La mínima más baja del país fue siempre la de la Base Belgrano II** (Antártida), los 12 meses, con un piso de −43,2 °C en septiembre.
- Faltan muchos más datos de `TMAX` (2.163 filas) que de `TMIN` (591 filas). Formosa Aero, por ejemplo, tiene dato de `TMAX` en solo 262 de 365 días.

## Limitaciones

- **Solo cubre un año**, por lo que "máximo del período" no es un récord histórico.
- **Los promedios son simples entre estaciones**, sin ponderar por zona: mezclan estaciones de la Antártida, Patagonia y el norte. Sirven como indicador general, no como "temperatura de Argentina".
- **La comparación de Rafaela es contra los extremos de todo el país**, no contra estaciones vecinas. La mínima del país siempre corresponde a una base antártica, así que no es una referencia comparable con una ciudad del centro del país; la comparación de máximas es más informativa.
- **El umbral de 35 °C es arbitrario** y no es la definición oficial de ola de calor del SMN.
- **El formato del archivo es específico:** columnas de ancho fijo y Latin-1. Si el SMN lo cambia, hay que ajustar `00_lecturas.sql`.
- **Sintaxis propia de DuckDB:** `read_csv`, `getvariable`, `FILTER` y `QUALIFY`. En otro motor habría que adaptarla.
- Los datos faltantes no se imputan: las estadísticas se calculan solo con los datos disponibles.
- La carpeta `results/` contiene los resultados de la corrida con el archivo anual; si se ejecuta con la muestra y el mismo `--results`, se sobrescriben.

## Fuente y licencia de los datos

Datos del Servicio Meteorológico Nacional (SMN), Argentina, publicados como datos abiertos. Se cita al SMN como fuente, según su política de datos abiertos.