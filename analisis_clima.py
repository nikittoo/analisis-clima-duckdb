import argparse
import csv
import glob
import sys
import time
from pathlib import Path

import duckdb

# Directorio base (donde esta este script) y carpeta de consultas SQL, independientemente donde se ejecute
BASE_DIR = Path(__file__).resolve().parent
CARPETA_SQL = BASE_DIR / "queries"

# 	Listas con el orden de ejecucion
VISTAS = ["00_lecturas", "02_lecturas_limpias"]
CONSULTAS = [
    ("01_calidad_datos", "Calidad de los datos crudos", None),
    ("03_promedio_mensual", "Promedio mensual de temperaturas", None),
    ("04_maximo_historico_por_estacion", "Extremos por estacion (10 mas calurosas)", 10),
    ("05_dias_calurosos", "Dias con 35 grados o mas (top 10)", 10),
    ("06_rafaela_vs_pais", "Rafaela contra los extremos del pais", None),
]


def parsear_argumentos() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Analisis de temperaturas del SMN con DuckDB (consulta directa sobre el archivo)."
    )
    parser.add_argument(
        "--input",
        default=str(BASE_DIR / "data" / "sample" / "observaciones20261130.txt"),
        help="Archivo del SMN (admite patrones como data/raw/*.txt)",
    )
    parser.add_argument(
        "--results",
        type=Path,
        default=BASE_DIR / "results",
        help="Carpeta donde se guardan los resultados en CSV",
    )
    return parser.parse_args()


def leer_sql(nombre: str) -> str: # Lee un .sql y descarta todo lo que haya después del último ;
    """Lee un .sql y descarta todo lo que haya despues del ultimo punto y coma."""
    texto = (CARPETA_SQL / f"{nombre}.sql").read_text(encoding="utf-8")
    return texto[: texto.rindex(";") + 1] if ";" in texto else texto


def imprimir_tabla(columnas, filas, maximo=None) -> None:
    """Imprime una tabla de texto alineada (sin depender de Pandas)."""
    visibles = filas if maximo is None else filas[:maximo]
    celdas = [[("NULL" if v is None else str(v)) for v in fila] for fila in visibles]
    anchos = [max(len(c), *(len(f[i]) for f in celdas)) if celdas else len(c)
              for i, c in enumerate(columnas)]
    print("  " + " | ".join(c.ljust(a) for c, a in zip(columnas, anchos)))
    print("  " + "-+-".join("-" * a for a in anchos))
    for fila in celdas:
        print("  " + " | ".join(v.ljust(a) for v, a in zip(fila, anchos)))
    if maximo is not None and len(filas) > maximo:
        print(f"  ... ({len(filas)} filas en total; el CSV tiene todas)")


def guardar_csv(carpeta: Path, nombre: str, columnas, filas) -> None: # Guarda el resultado completo de cada consulta en results/
    carpeta.mkdir(parents=True, exist_ok=True)
    with open(carpeta / f"{nombre}.csv", "w", newline="", encoding="utf-8") as f:
        escritor = csv.writer(f)
        escritor.writerow(columnas)
        escritor.writerows(filas)


def main() -> int:
    args = parsear_argumentos()

    if not glob.glob(args.input): # Verifica que exista el archivo (o que el patrón encuentre algo) antes de arrancar
        print(f"ERROR: no se encontro el archivo de entrada: {args.input}")
        return 1

    con = duckdb.connect(database=":memory:")  # motor embebido: no se crea ningun archivo de base de datos
    con.execute("SET VARIABLE archivo = ?", [args.input])

    try:
        for nombre in VISTAS:
            con.execute(leer_sql(nombre))

        print(f"Archivo: {args.input}\n")
        tiempos = []
        
        for nombre, titulo, maximo in CONSULTAS:
            inicio = time.perf_counter() # Mide cuánto tarda cada consulta
            cursor = con.execute(leer_sql(nombre))
            filas = cursor.fetchall()
            ms = (time.perf_counter() - inicio) * 1000
            columnas = [d[0] for d in cursor.description]

            print(f"== {nombre}: {titulo} ==")
            imprimir_tabla(columnas, filas, maximo)
            print()
            guardar_csv(args.results, nombre, columnas, filas)
            tiempos.append((nombre, len(filas), ms))
    except duckdb.Error as e:
        print(f"ERROR de DuckDB: {e}")
        return 1

    print("== Tiempos de respuesta (cada consulta lee el archivo completo) ==")
    for nombre, n, ms in tiempos:
        print(f"  {nombre:<36} {n:>4} filas  {ms:8.1f} ms")
    print(f"\nResultados guardados en: {args.results}")

    return 0


if __name__ == "__main__":
    sys.exit(main())