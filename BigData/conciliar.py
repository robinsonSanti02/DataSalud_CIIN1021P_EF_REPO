"""Compara todos los grupos y resume las cinco repeticiones por motor."""
import json
import statistics
from pathlib import Path

raiz=Path(__file__).resolve().parents[1]/"Evidencias"
sql=json.loads((raiz/"sql.json").read_text(encoding="utf-8"))
spark=json.loads((raiz/"spark.json").read_text(encoding="utf-8"))
assert sql["resultados"]==spark["resultados"],"Los resultados por año y departamento difieren."
grupos=sql["resultados"]
comparacion={"grupos_iguales":len(grupos),"filas":sum(r["filas"] for r in grupos),"suma":sum(r["suma"] for r in grupos)}
for motor, datos in [("SQL Server",sql),("Spark",spark)]:
    tiempos=datos["corridas_ms"]
    comparacion[motor]={"version":datos["motor"],"corridas_ms":tiempos,"mediana_ms":statistics.median(tiempos),"min_ms":min(tiempos),"max_ms":max(tiempos)}
(raiz/"comparacion.json").write_text(json.dumps(comparacion,indent=2,ensure_ascii=False),encoding="utf-8")
print(json.dumps(comparacion,ensure_ascii=False,indent=2))
