"""Despliega DataSalud_EF en SQL Server, carga ambos extractos y guarda evidencias."""
import argparse
import csv
import hashlib
import json
import os
import re
import statistics
import time
import xml.etree.ElementTree as ET
from pathlib import Path
import pymssql

RAIZ = Path(__file__).resolve().parents[1]
EVID = RAIZ / "Evidencias"


def evidencia(nombre, datos):
    (EVID / nombre).write_text(json.dumps(datos, ensure_ascii=False, indent=2, default=str), encoding="utf-8")


def ejecutar_archivo(cur, relativo):
    ultimo = []
    for lote in re.split(r"^\s*GO\s*$", (RAIZ / relativo).read_text(encoding="utf-8"), flags=re.M | re.I):
        if not lote.strip():
            continue
        cur.execute(lote)
        while True:
            if cur.description:
                campos = [x[0] for x in cur.description]
                filas = cur.fetchall()
                if filas:
                    ultimo = [dict(zip(campos, fila)) for fila in filas]
            if not cur.nextset():
                break
    return ultimo


def importar(cur):
    entradas = [("Datos/indicadores.csv","dbo.CatalogoIndicador"),("Datos/ipress_region.csv","stg.IPRESS"),("Datos/ira_region.csv","stg.IRA")]
    cur.execute("BEGIN TRANSACTION")
    try:
        cur.execute("""DECLARE @r int; EXEC @r=sys.sp_getapplock @Resource='EF_ENTRADAS',
                    @LockMode='Exclusive',@LockOwner='Transaction'; IF @r<0 THROW 51013,'Carga ocupada.',1;""")
        for relativo, tabla in entradas:
            ruta = RAIZ / relativo
            with ruta.open("rb") as f:
                digest = hashlib.file_digest(f,"sha256").hexdigest()
            cur.execute("SELECT SHA256 FROM dbo.Fuente WHERE Archivo=%s", (ruta.name,))
            fila = cur.fetchone()
            if fila:
                if fila[0] != digest:
                    raise ValueError(f"El archivo {ruta.name} cambió. Utilice otra base de ensayo para una nueva versión.")
                continue
            cur.execute("SELECT COUNT_BIG(*) FROM " + tabla)
            if cur.fetchone()[0]:
                raise ValueError(f"{tabla} ya contiene datos sin manifiesto de origen.")
            with ruta.open(encoding="utf-8", newline="") as f:
                lector = csv.reader(f)
                n = len(next(lector))
                sql = "INSERT " + tabla + " VALUES (" + ",".join(["%s"]*n) + ")"
                from itertools import islice
                total = 0
                while lote := list(islice(lector, 500)):
                    cur.executemany(sql, [tuple(x) for x in lote], batch_size=100)
                    total += len(lote)
            cur.execute("INSERT dbo.Fuente(Archivo,SHA256,Filas) VALUES(%s,%s,%s)",(ruta.name,digest,total))
        cur.execute("COMMIT")
    except Exception:
        cur.execute("IF XACT_STATE()<>0 ROLLBACK")
        raise


def consultar(cur, sql):
    cur.execute(sql)
    campos = [x[0] for x in cur.description]
    return [dict(zip(campos, fila)) for fila in cur.fetchall()]


def medir(cur, sql):
    canon = consultar(cur, sql)
    tiempos = []
    for _ in range(5):
        inicio = time.perf_counter()
        resultado = consultar(cur, sql)
        tiempos.append(round((time.perf_counter()-inicio)*1000,3))
        assert canon == resultado
    return {"corridas_ms":tiempos, "mediana_ms":statistics.median(tiempos), "resultados":canon}


def guardar_plan(cur, sql, etapa):
    cur.execute("SET STATISTICS XML ON")
    try:
        cur.execute(sql)
        plan = None
        while True:
            for fila in cur.fetchall() if cur.description else []:
                if len(fila)==1 and isinstance(fila[0],str) and "ShowPlanXML" in fila[0]:
                    plan = fila[0]
            if not cur.nextset():
                break
    finally:
        cur.execute("SET STATISTICS XML OFF")
    if not plan:
        raise ValueError("El motor no devolvió el plan de ejecución real.")
    (EVID / ("plan_"+etapa+".sqlplan")).write_text(plan,encoding="utf-8")
    raiz = ET.fromstring(plan)
    ops = [e.get("PhysicalOp") for e in raiz.findall(".//{*}RelOp")]
    lecturas = sum(int(e.get("ActualLogicalReads","0")) for e in raiz.findall(".//{*}RunTimeCountersPerThread"))
    return {"operadores":ops,"lecturas_logicas_plan":lecturas}


def pruebas(cur):
    cur.execute("SELECT dbo.fn_AnioValido(1899),dbo.fn_AnioValido(2000),dbo.fn_AnioValido(2101),dbo.fn_AnioValido(NULL)")
    funcion = list(cur.fetchone())
    assert funcion == [False,True,False,False]
    cur.execute("BEGIN TRANSACTION")
    try:
        cur.execute("""INSERT dbo.IPRESS(Codigo,Nombre,Departamento,Provincia,Distrito,Ubigeo)
                    VALUES('PRUEBA-EF','Control','LA LIBERTAD','TRUJILLO','TRUJILLO','130101');
                    UPDATE dbo.IPRESS SET Nombre='Control actualizado' WHERE Codigo='PRUEBA-EF';
                    DELETE FROM dbo.IPRESS WHERE Codigo='PRUEBA-EF';""")
        auditoria = consultar(cur,"SELECT Tabla,Operacion,Clave,Filas FROM dbo.LogAuditoria WHERE Clave='PRUEBA-EF' ORDER BY Id")
        assert [r["Operacion"] for r in auditoria]==["INSERT","UPDATE","DELETE"]
    finally:
        cur.execute("IF XACT_STATE()<>0 ROLLBACK")
    cur.execute("""BEGIN TRY
        BEGIN TRANSACTION; UPDATE TOP (1) dbo.Morbilidad SET Casos=-1;
        ROLLBACK; SELECT 0 AS error;
        END TRY BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK; SELECT ERROR_NUMBER() AS error; END CATCH""")
    error = cur.fetchone()[0]
    assert error==51001
    permisos=[]
    pares=[("prueba_admin","EXEC dbo.usp_CargarIPRESS","DELETE FROM dbo.LogAuditoria WHERE 1=0"),
           ("prueba_analista","SELECT TOP(1) Casos FROM dw.vMorbilidad","UPDATE dbo.Morbilidad SET Casos=0 WHERE 1=0"),
           ("prueba_auditor","SELECT TOP(1) Id FROM dbo.LogAuditoria","DELETE FROM dbo.LogAuditoria WHERE 1=0")]
    for usuario,permitida,denegada in pares:
        cur.execute("EXECUTE AS USER = '"+usuario+"'")
        try:
            cur.execute("BEGIN TRANSACTION")
            cur.execute(permitida)
            if cur.description:
                cur.fetchall()
            cur.execute("ROLLBACK")
            try:
                cur.execute(denegada)
            except pymssql.DatabaseError as exc:
                numero = exc.args[0]
            else:
                raise AssertionError(f"Permiso excesivo: {usuario}")
            assert numero==229,numero
            permisos.append({"usuario":usuario,"accion_permitida":permitida,"accion_denegada":denegada,"error_denegacion":numero})
        finally:
            cur.execute("IF XACT_STATE()<>0 ROLLBACK; REVERT;")
    return {"anios_probados":[1899,2000,2101,None],"fn_anio_valido":funcion,"log_dml":auditoria,
            "error_integridad_negativo":error,"roles":permisos}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--respaldo",action="store_true",help="Crea dos respaldos y restaura una base separada.")
    args=parser.parse_args()
    host=os.environ.get("DATASALUD_SQL_HOST","localhost")
    port=os.environ.get("DATASALUD_SQL_PORT","1433")
    with pymssql.connect(server=host,port=port,user=os.environ.get("DATASALUD_SQL_USER"),
            password=os.environ.get("DATASALUD_SQL_PASSWORD"),database="master",autocommit=True,charset="UTF-8",timeout=240) as con:
        cur=con.cursor()
        for f in ("SQL/01_esquema.sql","SQL/02_automatizacion.sql","DW/01_dimensional.sql","SQL/03_roles.sql"):
            ejecutar_archivo(cur,f)
        print("Esquema y cinco objetos compilados.",flush=True)
        importar(cur)
        print("Staging conciliado.",flush=True)
        for _ in range(2):
            for proc in ("dbo.usp_CargarIPRESS","dbo.usp_CargarMorbilidad","dw.usp_CargarDataWarehouse"):
                cur.execute("EXEC "+proc)
        log=consultar(cur,"SELECT Id,Proceso,Estado,Leidas,Insertadas,Detalle FROM dbo.LogCarga ORDER BY Id")
        cur.execute("SELECT COUNT_BIG(*),SUM(Casos) FROM dw.FactMorbilidad")
        filas,suma=cur.fetchone()
        cur.execute("SELECT COUNT_BIG(*) FROM dw.FactIPRESS")
        establecimientos=cur.fetchone()[0]
        assert (filas,suma,establecimientos)==(748615,3960488,677)
        dims={}
        for tabla in ["DimPeriodo","DimUbicacion","DimDiagnostico","DimGrupoEtario","DimIndicador","DimIPRESS"]:
            cur.execute("SELECT COUNT_BIG(*) FROM dw."+tabla);dims[tabla]=cur.fetchone()[0]
        evidencia("etl.json",{"filas_hecho":filas,"suma":suma,"ipress":establecimientos,"dimensiones":dims,"log":log})
        evidencia("objetos_y_roles.json",pruebas(cur))
        print("ETL, función, triggers y roles comprobados.",flush=True)
        critica="""SELECT Departamento,Indicador,COUNT_BIG(*) AS Filas,SUM(Casos) AS Suma FROM dbo.Morbilidad
                    WHERE Anio=2025 GROUP BY Departamento,Indicador ORDER BY Departamento,Indicador OPTION(RECOMPILE)"""
        cur.execute("SELECT COUNT(*) FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.Morbilidad') AND name='IX_Morbilidad_Anio_Indicador'")
        if not cur.fetchone()[0]:
            antes=medir(cur,critica);antes.update(guardar_plan(cur,critica,"antes"))
            ejecutar_archivo(cur,"SQL/05_indice.sql")
            despues=medir(cur,critica);despues.update(guardar_plan(cur,critica,"despues"))
            assert antes["resultados"]==despues["resultados"]
            evidencia("indice.json",{"antes":antes,"despues":despues})
        datos=medir(cur,(RAIZ/"BigData/comparar.sql").read_text(encoding="utf-8"))
        cur.execute("SELECT CONVERT(varchar(48),SERVERPROPERTY('ProductVersion')),CONVERT(varchar(80),SERVERPROPERTY('Edition'))")
        version,edicion=cur.fetchone()
        datos.update(motor="SQL Server "+version,edicion=edicion)
        evidencia("sql.json",datos)
        cur.execute("SELECT COUNT_BIG(*) FROM dbo.LogAuditoria WHERE Operacion='VALIDADO'")
        print("Comparación SQL terminada.",flush=True)
        if args.respaldo:
            rest=ejecutar_archivo(cur,"SQL/04_respaldo.sql")
            assert len(rest)==1 and rest[0]["Estado"]=="ONLINE" and rest[0]["FilasMorbilidad"]==filas and rest[0]["Suma"]==suma and rest[0]["IPRESS"]==establecimientos
            evidencia("restauracion.json",{"cadena":["FULL","DIFFERENTIAL"],"verifyonly":"ambos con CHECKSUM",
                "dbcc_checkdb":"completado sin errores", "resultado":rest})
            print("Restauración y DBCC CHECKDB validados.",flush=True)


if __name__=="__main__":
    main()
