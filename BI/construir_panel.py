"""Agrupa el extracto regional y genera una visualización HTML autónoma."""
import csv
import json
from collections import Counter
from pathlib import Path
p = Path(__file__).resolve().parents[1]
with (p/"Datos/indicadores.csv").open(encoding="utf-8") as f:
    catalogo = list(csv.DictReader(f))
datos = {}
geografia = {}
with (p/"Datos/ira_region.csv").open(encoding="utf-8",newline="") as f:
    for r in csv.DictReader(f):
        geo = r["ubigeo"]
        geografia[geo] = [r["provincia"],r["distrito"]]
        fila = datos.setdefault((int(r["ano"]),geo),[0]*8)
        fila[0] += 1
        for j, m in enumerate(catalogo):
            fila[j+1] += int(r[m["indicador"]])
with (p/"Datos/ipress_region.csv").open(encoding="utf-8",newline="") as f:
    ipress = Counter(r["ubigeo"] for r in csv.DictReader(f))
salida = {"territorios":{g:[*v,ipress[g]] for g,v in sorted(geografia.items())},
          "indicadores":[r["etiqueta"] for r in catalogo],
          "series":[[a,g,*v] for (a,g),v in sorted(datos.items())]}
datos_dw = json.loads((p/"BI/datos_dw.json").read_text(encoding="utf-8"))
if datos_dw != salida:
    raise ValueError("El almacén y los extractos regionales difieren. Revise la exportación.")
totales = {codigo: sum(int(fila[3+i]) for fila in datos_dw["series"]) for i,codigo in enumerate([r["indicador"] for r in catalogo])}
controles = {"neumonias_men5":32855,"neumonias_60mas":17600,"hospitalizados_men5":10921,"defunciones_60mas":2694}
for codigo, esperado in controles.items():
    if totales[codigo] != esperado:
        raise ValueError(f"El KPI {codigo} no concilia: {totales[codigo]} != {esperado}")
responsable = "Analista de datos de DIRESA La Libertad, después de cada ETL conciliado"
control = "Conteos enteros no negativos; clave territorial-temporal validada; no interpretar como personas únicas ni como tasa"
kpis = {
    "periodo": "2000-2025",
    "fuente": "Datos/ira_region.csv; dw.vMorbilidad; dataset MINSA de vigilancia IRA",
    "responsable_actualizacion": responsable,
    "control_calidad": control,
    "indicadores": {
        "neumonias_men5": {"nombre":"Neumonía en menores de 5 años", "formula":"SUM(Casos) WHERE Indicador='neumonias_men5'", "valor":totales["neumonias_men5"]},
        "neumonias_60mas": {"nombre":"Neumonía en personas de 60 años a más", "formula":"SUM(Casos) WHERE Indicador='neumonias_60mas'", "valor":totales["neumonias_60mas"]},
        "hospitalizados_men5": {"nombre":"Hospitalizaciones en menores de 5 años", "formula":"SUM(Casos) WHERE Indicador='hospitalizados_men5'", "valor":totales["hospitalizados_men5"]},
        "defunciones_60mas": {"nombre":"Defunciones en personas de 60 años a más", "formula":"SUM(Casos) WHERE Indicador='defunciones_60mas'", "valor":totales["defunciones_60mas"]}
    }
}
(p/"Evidencias/kpis.json").write_text(json.dumps(kpis,ensure_ascii=False,indent=2),encoding="utf-8")
(p/"Evidencias/conciliacion_panel.json").write_text(json.dumps(
    {"grupos_anio_ubigeo": len(datos_dw["series"]), "indicadores_por_grupo":len(catalogo),
     "territorios":len(datos_dw["territorios"]), "igualdad_exacta": True,
     "kpis_sanitarios": {k:v["valor"] for k,v in kpis["indicadores"].items()}}, indent=2,ensure_ascii=False),encoding="utf-8")
modelo=(p/"BI/plantilla.html").read_text(encoding="utf-8")
(p/"BI/Panel_DataSalud.html").write_text(modelo.replace("__DATOS_REGIONALES__",json.dumps(datos_dw,ensure_ascii=False,separators=(",",":")).replace("</","<\\/")),encoding="utf-8")
