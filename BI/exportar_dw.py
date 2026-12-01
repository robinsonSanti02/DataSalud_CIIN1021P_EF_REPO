"""Exporta el conjunto OLAP desde el almacén dimensional desplegado por reproducir_sql.py."""
import csv
import json
import os
from pathlib import Path
import pymssql

base=Path(__file__).resolve().parents[1]
with (base/"Datos/indicadores.csv").open(encoding="utf-8") as f:
    catalogo=list(csv.DictReader(f))
orden={m["indicador"]:i for i,m in enumerate(catalogo)}
with pymssql.connect(server=os.environ.get("DATASALUD_SQL_HOST","localhost"),
        port=os.environ.get("DATASALUD_SQL_PORT","1433"),user=os.environ.get("DATASALUD_SQL_USER"),
        password=os.environ.get("DATASALUD_SQL_PASSWORD"),database="DataSalud_EF",charset="UTF-8") as cx:
    cur=cx.cursor()
    cur.execute("""SELECT u.Ubigeo,u.Provincia,u.Distrito,COUNT(f.IPRESSKey)
                   FROM dw.DimUbicacion u LEFT JOIN dw.DimIPRESS i ON i.UbicacionKey=u.UbicacionKey
                   LEFT JOIN dw.FactIPRESS f ON f.IPRESSKey=i.IPRESSKey
                   GROUP BY u.Ubigeo,u.Provincia,u.Distrito ORDER BY u.Ubigeo""")
    geos={g:[prov,dist,n] for g,prov,dist,n in cur}
    cur.execute("""SELECT Anio,Ubigeo,Indicador,COUNT_BIG(*) Filas,SUM(Casos) Valor
                   FROM dw.vMorbilidad GROUP BY Anio,Ubigeo,Indicador ORDER BY Anio,Ubigeo,Indicador""")
    series={}
    for anio,geo,indicador,n,valor in cur:
        clave=(anio,geo)
        grupo=series.setdefault(clave,{"n":n,"medidas":[None]*len(orden)})
        if grupo["n"]!=n or grupo["medidas"][orden[indicador]] is not None:
            raise ValueError("Grano irregular en la exportación DW.")
        grupo["medidas"][orden[indicador]]=int(valor)
salida=[]
for (anio,geo),v in sorted(series.items()):
    if None in v["medidas"]:raise ValueError("Falta una medida de vigilancia.")
    salida.append([anio,geo,v["n"],*v["medidas"]])
data={"territorios":geos,"indicadores":[i["etiqueta"] for i in catalogo],"series":salida}
(base/"BI/datos_dw.json").write_text(json.dumps(data,ensure_ascii=False,separators=(",",":")),encoding="utf-8")
print(len(salida),"grupos año–ubigeo exportados desde dw.vMorbilidad.")
