# DataSalud Perú

Proyecto integrador CIIN1021P para la DIRESA La Libertad. Equipo de la entrega: Robinson Santisteban, Diego Yzarra y Jazmin Canchari. Docente: Hugo Alejandro Mamanchura Lima.

## Abrir la demostración

1. Extraiga la carpeta completa. En Windows puede utilizar **D:\DataSalud_CIIN1021P_EF_REPO**.
2. Abra **BI/Panel_DataSalud.html** en un navegador. Contiene los datos regionales verificados y funciona sin servidor ni conexión. La vista «Todos» suma siete indicadores. Seleccione un evento para interpretarlo.
3. Para la sustentación, siga **docs/sustentacion.md** o **docs/Guion_sustentacion.pdf**. **SQL/06_demostracion.sql** demuestra automatización y permisos en la base desplegada. **BI/DATASALUD_PERU_FINAL.pbix** conserva el informe original del equipo y su modelo importado. La versión de exposición con cuatro KPI sanitarios, filtros territoriales/temporales y orden cronológico revisado es el HTML. El PBIX conserva la implementación original del equipo; su tarjeta histórica «Total Casos» representa la suma de siete medidas y no debe interpretarse como pacientes únicos.
4. El informe final con el anexo oficial se encuentra en **docs/DataSalud_CIIN1021P_EF.pdf**.
5. Las corridas del notebook están incorporadas en **BigData/analisis.ipynb**. Los resultados tabulares, planes reales y capturas están en **Evidencias/**.

## Trazabilidad de las fuentes

- Vigilancia IRA: https://www.datosabiertos.gob.pe/dataset/vigilancia-epidemiologica-de-infecciones-respiratorias-agudas-ira. La ficha del portal muestra modificación 2026-10-21 y licencia Open Data Commons Attribution.
- IPRESS: https://www.datosabiertos.gob.pe/dataset/minsa-ipress. La ficha muestra modificación 2025-08-07 y no especifica licencia. La información se atribuye a SUSALUD en la descripción del portal.
- Las copias de trabajo se incorporaron al entorno el 2026-11-26 y sus huellas SHA-256 se verificaron el 2026-11-29. No se conserva comprobante de la descarga original; por ello, no se confunde la fecha de modificación del portal con la fecha de descarga.

## Herramientas y formato del dashboard

Power BI Desktop se utilizó como herramienta gratuita de autoría del PBIX y figura expresamente como formato admitido en el desafío. Es software propietario, no de código abierto. Para facilitar inspección y reproducción sin conexión, se entrega además `BI/Panel_DataSalud.html`, implementado en HTML/CSS/JavaScript y exportable, con cuatro KPI sanitarios que responden a filtros de año y territorio. Las imágenes `Evidencias/panel_regional.png` y `panel_neumonia.png` son previsualizaciones estáticas; la interacción se comprueba abriendo el HTML.

## Entorno de reproducción

Se probó Python 3.12, SQL Server 2022 Developer (16.0.4325.4), MongoDB Community 7.0.15 con autenticación local, Java 21 y PySpark 4.0.1. Para probar desde Windows se puede usar una instancia de SQL Server Developer o Express con TCP habilitado y acceso autorizado. Power BI Desktop permite inspeccionar el PBIX. La edición Developer se utilizó para pruebas académicas. Python, PySpark, Git y el controlador PyMongo son de código abierto. El panel HTML local es una exportación gratuita que permite verificar la misma agregación sin instalar Power BI Desktop.

El archivo Git transportable se encuentra en la raíz del ZIP. Para clonar con historial desde la carpeta extraída:

```powershell
git clone ./DataSalud_EF.bundle ../DataSalud_EF_git
```

### 1. Datos y dependencias

El ZIP incluye **Datos/ira_region.csv**, **Datos/ipress_region.csv** y el catálogo de siete indicadores. **Datos/fuentes.json** identifica cada CSV nacional por esquema, codificación, tamaño y SHA-256 e identifica también el recorte regional. Se han excluido atributos de personas de la exportación institucional.

```powershell
py -3.12 -m venv .venv
.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

Opcional: si dispone de las dos copias nacionales referidas en el manifiesto puede reconstruir los extractos con `python herramientas/preparar_fuentes.py D:\DataSalud\Fuentes Datos`. Para una actualización del portal cree otro directorio de datos y valide los cambios antes de sustituir la versión usada en el proyecto.

### 2. SQL Server, transacciones y permisos

Utilice una instancia de laboratorio donde tenga autorización para crear la base **DataSalud_EF** y para los simulacros de copia y restauración. El usuario que ejecuta SQL Server necesita permisos de escritura en los directorios configurados en la instancia. Los archivos del equipo en BD_DataSaludPeru son independientes.

```powershell
$env:DATASALUD_SQL_HOST = Read-Host "Servidor SQL (por ejemplo localhost)"
$env:DATASALUD_SQL_PORT = Read-Host "Puerto TCP de la instancia"
$cred = Get-Credential -Message "Acceso autorizado de laboratorio"
$env:DATASALUD_SQL_USER = $cred.UserName
$env:DATASALUD_SQL_PASSWORD = $cred.GetNetworkCredential().Password
python herramientas/reproducir_sql.py --respaldo
python BI/exportar_dw.py
python BI/construir_panel.py
```

El ejecutor aplica **SQL/01_esquema.sql**, **SQL/02_automatizacion.sql**, **DW/01_dimensional.sql** y **SQL/03_roles.sql**. Carga staging con transacción y coteja las huellas al repetir la importación. A continuación ejecuta dos veces el ETL, prueba los dos triggers, la función y los permisos. Captura los planes antes/después de **SQL/05_indice.sql** si el índice aún no existe. El ensayo con índice existente conserva el historial de su creación. Cada simulacro de respaldo genera una base de restauración independiente y dos archivos con sufijo único. Repetir la carga sobre una base previamente poblada dará cero altas desde la primera de las dos corridas.

La carga toma como entrada una versión inmutable identificada por huella, y rechaza versiones distintas que requieren un proceso de actualización. Para reproducir las métricas «antes del índice» y las primeras 748 615 altas, utilice una instancia de laboratorio nueva. **SQL/06_demostracion.sql** revierte los cambios temporales usados en la prueba de auditoría, muestra el log y comprueba el error de permiso 229.

### 3. MongoDB con los datos reales

Inicie su MongoDB de laboratorio con autenticación y un usuario con permiso de lectura/escritura sobre **DataSaludEF**. Cargue en la variable **DATASALUD_MONGO_URI** la URI autenticada del entorno y ejecute `python NoSQL/crud_minsa.py`. La colección se crea con doce documentos provinciales. El ensayo CRUD usa una copia identificada como prueba y conserva el documento original. El script guarda los resultados en **Evidencias/mongodb_crud.json**. La captura del servidor sin control de acceso corresponde al prototipo inicial con datos DEMO. La versión actual del script consulta `connectionStatus` y se detiene si no encuentra un usuario autenticado; la salida JSON anterior todavía no contiene esa comprobación, por lo que se debe volver a ejecutar antes de entregar.

### 4. PySpark y tiempos comparables

Con Java y Python disponibles, inicie `python -m jupyterlab BigData/analisis.ipynb` y ejecute todas las celdas en orden. Las rutas son relativas al proyecto. También se puede usar `python -m jupyter nbconvert --to notebook --execute --inplace BigData/analisis.ipynb`. Después de las pruebas SQL y Spark, ejecute `python BigData/conciliar.py`. El programa compara las 26 filas anuales, sus claves, conteos y sumas antes de resumir los tiempos. Ambos motores cronometran una consulta sobre la relación larga, ya preparada. La duración de importación queda fuera de la medición.

### 5. Validar el panel

**BI/exportar_dw.py** extrae año, ubigeo, indicador, conteo y suma desde la vista del DW, junto con el catálogo IPRESS. **BI/construir_panel.py** compara el resultado con una agregación independiente de los CSV y genera el HTML únicamente si coinciden todas las claves y valores. **BI/olap.sql** permite verificar la selección por indicador y la jerarquía provincial/distrital en SQL Server. Los años del gráfico se presentan en orden ascendente.

## Evidencia de referencia

| Archivo | Resultado de la ejecución entregada |
| --- | --- |
| Evidencias/etl.json | 748 615 hechos de vigilancia, 677 establecimientos y cero altas nuevas al repetir. |
| Evidencias/objetos_y_roles.json | Función de año validada, tres operaciones DML registradas, error de integridad 51001 y tres denegaciones 229. |
| Evidencias/indice.json y plan_*.sqlplan | Consulta de 2025 con 11 345 lecturas lógicas antes y 281 después. |
| Evidencias/restauracion.json | FULL y diferencial verificados y restaurados, DBCC CHECKDB completado y base ONLINE. |
| Evidencias/mongodb_crud.json | Doce resúmenes MINSA. Alta, lectura, modificación y eliminación controladas. |
| Evidencias/comparacion.json | 26 resultados idénticos. Cinco tiempos y mediana por motor. |
| Evidencias/conciliacion_panel.json, kpis.json y olap.json | 2 160 grupos año–ubigeo conciliados; cuatro KPI sanitarios y navegación regional, provincial y distrital verificada. |
| Evidencias/capturas_del_avance.pdf, Evidencias/indice_evidencias.md y Evidencias/Capturas/ | Capturas organizadas de SQL Server, roles, respaldo/restauración, MongoDB de demostración y Power BI. El JSON CRUD actual no registra autenticación; debe regenerarse con la versión actual del script antes de afirmar que se verificó. |
| docs/Declaracion_IA_UPN.docx | Formato oficial del aula con las categorías de uso de IA consignadas. Se incorpora también al informe final. |

El 60 % de la EF corresponde al proyecto y su sustentación, y el 40 % a las actividades de laboratorio. La ejecución del proyecto y la defensa individual se evalúan con sus instrumentos respectivos.
