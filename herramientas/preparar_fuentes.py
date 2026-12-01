"""Construye el extracto territorial y conserva la huella de cada entrada del MINSA."""
import argparse
import csv
import hashlib
import json
from collections import Counter
from pathlib import Path

INDICADORES = [
    ("ira_no_neumonia", "IRA sin neumonía", "IRA sin neumonía", "No aplica"),
    ("neumonias_men5", "Neumonía en menores de 5 años", "Neumonía", "Menores de 5 años"),
    ("neumonias_60mas", "Neumonía de 60 años a más", "Neumonía", "60 años a más"),
    ("hospitalizados_men5", "Hospitalizaciones en menores de 5 años", "Hospitalización", "Menores de 5 años"),
    ("hospitalizados_60mas", "Hospitalizaciones de 60 años a más", "Hospitalización", "60 años a más"),
    ("defunciones_men5", "Defunciones en menores de 5 años", "Defunción", "Menores de 5 años"),
    ("defunciones_60mas", "Defunciones de 60 años a más", "Defunción", "60 años a más"),
]
IPRESS = {"Código Único": "codigo", "Nombre del establecimiento": "nombre", "Departamento": "departamento",
          "Provincia": "provincia", "Distrito": "distrito", "UBIGEO": "ubigeo", "Categoria": "categoria", "Estado": "estado"}
OBLIGATORIOS = ("departamento", "provincia", "distrito", "ano", "semana", "sub_reg_nt", "ubigeo")


def huella(ruta):
    with ruta.open("rb") as archivo:
        return {"bytes": ruta.stat().st_size, "sha256": hashlib.file_digest(archivo, "sha256").hexdigest()}


def main(fuentes, destino):
    destino.mkdir(parents=True, exist_ok=True)
    informe = {}
    for nombre, salida, separador, cod in [
        ("datos_abiertos_vigilancia_iras_2000_2025.csv", "ira_region.csv", ";", "utf-8-sig"),
        ("IPRESS.csv", "ipress_region.csv", ",", "latin-1")]:
        ira = salida.startswith("ira")
        region = 0
        total = 0
        claves = set()
        repetidas = 0
        codigos = set()
        repetidos_nacional = 0
        faltantes = Counter()
        with (fuentes/nombre).open(encoding=cod, newline="") as entrada, (destino/salida).open("w", encoding="utf-8", newline="") as destino_csv:
            lector = csv.DictReader(entrada, delimiter=separador)
            columnas_fuente = lector.fieldnames.copy()
            columnas_salida = list(OBLIGATORIOS) + [i[0] for i in INDICADORES] if ira else list(IPRESS.values())
            escritor = csv.DictWriter(destino_csv, columnas_salida, lineterminator="\n")
            escritor.writeheader()
            for fila in lector:
                total += 1
                if not ira:
                    codigo = fila["Código Único"].strip()
                    repetidos_nacional += codigo in codigos
                    codigos.add(codigo)
                if fila["departamento" if ira else "Departamento"].strip().upper() != "LA LIBERTAD":
                    continue
                region += 1
                for campo, valor in fila.items():
                    if not (valor or "").strip():
                        faltantes[campo] += 1
                if ira:
                    registro = {k: fila[k].strip() for k in columnas_salida}
                    clave = tuple(registro[k] for k in ("ubigeo", "ano", "semana", "sub_reg_nt"))
                else:
                    registro = {dest: fila[src].strip() for src, dest in IPRESS.items()}
                    clave = registro["codigo"]
                repetidas += clave in claves
                claves.add(clave)
                escritor.writerow(registro)
        informe[nombre] = {**huella(fuentes/nombre), "esquema_original": columnas_fuente, "delimitador": separador,
                           "codificacion": cod, "filas_nacionales": total, "filas_regionales": region,
                           "claves_repetidas_regionales": repetidas, "vacios_regionales": dict(faltantes),
                           "extracto": salida, "huella_extracto": huella(destino/salida)}
        if not ira:
            informe[nombre]["codigos_repetidos_nacionales"] = repetidos_nacional
    with (destino/"indicadores.csv").open("w",encoding="utf-8",newline="") as f:
        writer = csv.writer(f,lineterminator="\n")
        writer.writerow(["indicador","etiqueta","diagnostico","grupo_etario"])
        writer.writerows(INDICADORES)
    (destino/"fuentes.json").write_text(json.dumps(informe, ensure_ascii=False, indent=2),encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("origen", type=Path)
    parser.add_argument("destino", type=Path)
    args = parser.parse_args()
    main(args.origen, args.destino)
