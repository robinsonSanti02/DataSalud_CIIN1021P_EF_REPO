"""MongoDB. Genera resúmenes provinciales reales y prueba CRUD en una copia temporal."""
import csv
import json
import os
import uuid
from collections import defaultdict
from pathlib import Path
from pymongo import MongoClient
from pymongo.errors import CollectionInvalid

RAIZ = Path(__file__).resolve().parents[1]


def main():
    with (RAIZ/"Datos/indicadores.csv").open(encoding="utf-8") as f:
        codigos = [r["indicador"] for r in csv.DictReader(f)]
    provincias = defaultdict(lambda: {"filas_fuente": 0, "medidas": dict.fromkeys(codigos, 0)})
    with (RAIZ/"Datos/ira_region.csv").open(encoding="utf-8", newline="") as f:
        for fila in csv.DictReader(f):
            registro = provincias[fila["provincia"]]
            registro["filas_fuente"] += 1
            for k in codigos:
                registro["medidas"][k] += int(fila[k])
    with MongoClient(os.environ["DATASALUD_MONGO_URI"], serverSelectionTimeoutMS=8000) as cliente:
        db = cliente["DataSaludEF"]
        estado_conexion = db.command("connectionStatus")
        usuarios_autenticados = estado_conexion.get("authInfo", {}).get("authenticatedUsers", [])
        if not usuarios_autenticados:
            raise RuntimeError("La conexión MongoDB no reporta un usuario autenticado. Configure DATASALUD_MONGO_URI con credenciales y authSource.")
        try:
            db.create_collection("vigilancia_provincial")
        except CollectionInvalid:
            pass
        col = db.vigilancia_provincial
        for provincia, datos in provincias.items():
            clave = f"IRA-LL-2000-2025-{provincia}"
            doc = {"_id": clave, "provincia": provincia, "departamento": "LA LIBERTAD",
                   "periodo": {"desde": 2000, "hasta": 2025}, "origen": "MINSA-IRA", **datos}
            col.replace_one({"_id": clave}, doc, upsert=True)
        original = col.find_one({"_id": "IRA-LL-2000-2025-TRUJILLO"})
        assert original and original["medidas"]["ira_no_neumonia"] > 0
        identificador = "PRUEBA-" + uuid.uuid4().hex
        temporal = {**original, "_id": identificador, "copia_prueba": True}
        res = col.insert_one(temporal)
        try:
            leido = col.find_one({"_id": identificador})
            actual = col.update_one({"_id": identificador}, {"$set": {"revision": {"estado": "verificado"}}})
            assert leido["medidas"] == original["medidas"] and actual.modified_count == 1
        finally:
            borrado = col.delete_one({"_id": identificador, "copia_prueba": True})
        assert borrado.deleted_count == 1 and col.find_one({"_id": original["_id"]}) == original
        evidencia = {"motor": "MongoDB " + cliente.server_info()["version"], "origen": "MINSA-IRA",
                     "autenticacion_verificada": bool(usuarios_autenticados),
                     "usuarios_autenticados": len(usuarios_autenticados),
                     "provincias": col.count_documents({"origen": "MINSA-IRA", "copia_prueba": {"$exists": False}}),
                     "documento_leido": original, "documentos_fuente": sum(r["filas_fuente"] for r in provincias.values()),
                     "create": int(res.acknowledged), "read": int(leido is not None), "update": actual.modified_count,
                     "delete": borrado.deleted_count, "original_conservado": True}
    salida = RAIZ/"Evidencias/mongodb_crud.json"
    salida.write_text(json.dumps(evidencia, indent=2,ensure_ascii=False),encoding="utf-8")
    print(salida.name, evidencia["provincias"], "provincias. CRUD", evidencia["create"], evidencia["read"], evidencia["update"], evidencia["delete"])


if __name__ == "__main__":
    main()
