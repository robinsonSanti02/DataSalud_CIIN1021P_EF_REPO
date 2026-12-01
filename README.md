# DataSalud Perú

Proyecto integrador del curso **Base de Datos Avanzadas y Big Data (CIIN1021P)**. La solución académica integra datos públicos del MINSA para apoyar el análisis de vigilancia de infecciones respiratorias agudas (IRA) y establecimientos de salud de la región La Libertad.

**Equipo**
- Robinson Santisteban
- Diego Yzarra
- Jazmin Canchari

**Docente:** Hugo Alejandro Mamanchura Lima.

## 1. Objetivo y arquitectura

El proyecto organiza el ciclo de vida de los datos mediante estos componentes:

1. **Preparación de fuentes:** extractos regionales de vigilancia IRA e IPRESS, con manifiesto de origen, esquema, calidad y huellas SHA-256.
2. **SQL Server:** staging, procedimientos almacenados, triggers de auditoría e integridad, función de validación, roles y respaldo/restauración.
3. **Data Warehouse:** modelo dimensional de hechos y dimensiones, con carga ETL y registro de ejecución.
4. **MongoDB:** colección de documentos con resúmenes provinciales y operaciones CRUD de prueba autenticadas.
5. **Apache Spark:** procesamiento local con PySpark y comparación de resultados con SQL Server.
6. **BI y OLAP:** dashboard HTML autónomo, archivo PBIX y consultas de análisis multidimensional.

La arquitectura es híbrida: SQL Server conserva la carga relacional y el almacén dimensional; MongoDB demuestra el manejo complementario de documentos semiestructurados; Spark se utiliza para contrastar el procesamiento analítico.

## 2. Abrir el proyecto y el dashboard

### Clonar el repositorio

En PowerShell:

    git clone https://github.com/robinsonSanti02/DataSalud_CIIN1021P_EF_REPO.git
    cd DataSalud_CIIN1021P_EF_REPO

También se puede descargar el ZIP generado por GitHub desde **Code → Download ZIP**. El repositorio no contiene un archivo DataSalud_EF.bundle ni un ZIP preconstruido.

### Abrir la demostración visual

Abra **BI/Panel_DataSalud.html** directamente en un navegador. Es una página autónoma, con datos incorporados y sin dependencias externas; no requiere servidor ni conexión a Internet.

El archivo **BI/DATASALUD_PERU_FINAL.pbix** conserva el informe original del equipo y su modelo importado. Para la sustentación, se recomienda utilizar el HTML interactivo como panel principal y el PBIX como artefacto adicional. En el PBIX, la tarjeta histórica «Total Casos» representa la suma de siete medidas y no debe interpretarse como pacientes únicos.

## 3. Fuentes y trazabilidad

Las fuentes de trabajo proceden del portal de datos abiertos:

- **Vigilancia epidemiológica de IRA (MINSA):** https://www.datosabiertos.gob.pe/dataset/vigilancia-epidemiologica-de-infecciones-respiratorias-agudas-ira
- **IPRESS:** https://www.datosabiertos.gob.pe/dataset/minsa-ipress

El repositorio incluye los extractos regionales y no las copias nacionales completas:

| Archivo incluido | Registros regionales | Contenido |
|---|---:|---|
| Datos/ira_region.csv | 106 945 | Vigilancia IRA, 2000–2025 |
| Datos/ipress_region.csv | 677 | Establecimientos IPRESS de La Libertad |
| Datos/indicadores.csv | 7 | Catálogo de indicadores utilizados |

**Datos/fuentes.json** conserva el esquema original, codificación, delimitador, conteos nacionales y regionales, problemas de calidad, licencia publicada y huellas SHA-256 de las fuentes y los extractos. La fuente nacional de IRA registra 2 340 865 filas y la fuente IPRESS 20 819 filas.

La ficha del portal IRA muestra modificación el 2026-10-21 y licencia Open Data Commons Attribution. La ficha IPRESS muestra modificación el 2025-08-07 y no especifica licencia. Las copias de trabajo se incorporaron al entorno el 2026-11-26 y sus huellas se verificaron el 2026-11-29. **No se conserva el comprobante de descarga original**, por lo que esas fechas no se presentan como fecha de descarga.

El manifiesto registra cero claves repetidas en los extractos regionales. También documenta los valores faltantes de campos de la fuente IPRESS y 26 códigos repetidos en el conjunto nacional de IPRESS. Para la exportación regional se seleccionaron campos institucionales necesarios para el análisis; no se incorporaron los campos de contacto personal del esquema original.

Si se dispone de las dos fuentes nacionales originales, se pueden reconstruir los extractos con:

    python herramientas/preparar_fuentes.py D:\DataSalud\Fuentes Datos

La carpeta de entrada debe contener los archivos nacionales con los nombres registrados en **Datos/fuentes.json**.

## 4. Herramientas y versiones registradas

- Python 3.12.14.
- SQL Server 2022 Developer, versión 16.0.4325.4.
- MongoDB 9.0.4, con autenticación local verificada.
- Apache Spark / PySpark 4.0.1, ejecutado en modo local local[2].
- JupyterLab y las dependencias Python fijadas en **requirements.txt**.
- Power BI Desktop para abrir el PBIX. Es una herramienta propietaria con edición de escritorio gratuita y está contemplada en el desafío; se entrega además el dashboard HTML autónomo para inspección sin Power BI.

SQL Server Developer se utilizó para desarrollo y pruebas académicas, no como licencia de producción. No se incluyen credenciales ni contraseñas en el repositorio.

## 5. Reproducción de las pruebas

### 5.1. Preparar Python

En PowerShell, desde la carpeta del repositorio:

    py -3.12 -m venv .venv
    .venv\Scripts\Activate.ps1
    python -m pip install -r requirements.txt

### 5.2. Desplegar SQL Server y ejecutar las pruebas

Se requiere una instancia de laboratorio autorizada, con TCP habilitado, permisos para crear la base **DataSalud_EF** y acceso de escritura del servicio SQL Server a sus directorios predeterminados de respaldo y datos.

Configure las variables de conexión en PowerShell:

    $env:DATASALUD_SQL_HOST = "localhost"
    $env:DATASALUD_SQL_PORT = "1433"
    $cred = Get-Credential
    $env:DATASALUD_SQL_USER = $cred.UserName
    $env:DATASALUD_SQL_PASSWORD = $cred.GetNetworkCredential().Password

Ejecute:

    python herramientas/reproducir_sql.py --respaldo

El ejecutor aplica **SQL/01_esquema.sql**, **SQL/02_automatizacion.sql**, **DW/01_dimensional.sql** y **SQL/03_roles.sql**; importa los extractos a staging; ejecuta dos veces los procedimientos de carga; valida la función, los triggers, los permisos y las métricas; y, al utilizar --respaldo, ejecuta el respaldo FULL/diferencial y la restauración de prueba.

La importación comprueba las huellas SHA-256 y rechaza una versión de fuente distinta de la ya registrada en la base. La carga ETL es idempotente: al repetirla sobre la misma fuente no debe generar nuevas altas. Para volver a medir el escenario «antes/después del índice», utilice una base de laboratorio nueva sin el índice; si el índice ya existe, el ejecutor conserva el resultado anterior y no repite esa medición.

Para la demostración manual en SSMS, utilice **SQL/06_demostracion.sql**. La política de respaldo también está documentada en **SQL/04_respaldo.sql** y el índice en **SQL/05_indice.sql**.

### 5.3. Exportar el Data Warehouse y reconstruir el panel

Con las variables de conexión SQL configuradas y la base cargada:

    python BI/exportar_dw.py
    python BI/construir_panel.py

El primer script exporta la vista dimensional a **BI/datos_dw.json**. El segundo compara los datos exportados con los extractos regionales, valida los cuatro KPI y genera **BI/Panel_DataSalud.html** desde la plantilla. Si las fuentes y el DW no concilian, la generación se detiene.

La operación OLAP de consulta anual y agregación territorial está en **BI/olap.sql**.

### 5.4. Ejecutar MongoDB

Inicie MongoDB en un entorno de laboratorio con autenticación. Configure una URI con un usuario autorizado y el parámetro authSource correcto:

    $env:DATASALUD_MONGO_URI = "mongodb://USUARIO:CLAVE@localhost:27017/?authSource=admin"
    python NoSQL/crud_minsa.py

El script comprueba connectionStatus y se detiene si la conexión no reporta un usuario autenticado. Crea o actualiza los doce resúmenes provinciales de MINSA y realiza las operaciones CRUD sobre una copia temporal, conservando el documento original. La evidencia se guarda en **Evidencias/mongodb_crud.json**.

### 5.5. Ejecutar Apache Spark

Con Java instalado y compatible con la versión de Spark, abra el notebook:

    jupyter lab BigData/analisis.ipynb

Ejecute las celdas en orden. El notebook utiliza PySpark en modo local. Después de completar la prueba de SQL Server y el notebook, genere la conciliación:

    python BigData/conciliar.py

El script compara los resultados por año y departamento de **Evidencias/sql.json** y **Evidencias/spark.json**, y escribe **Evidencias/comparacion.json**. La comparación utiliza cinco repeticiones por motor y no incluye el tiempo de importación de las fuentes.

## 6. Resultados registrados en las evidencias

Los valores siguientes corresponden a los archivos JSON y planes de ejecución versionados en **Evidencias/**:

| Prueba | Resultado registrado |
|---|---|
| ETL | 748 615 filas de hechos, suma de indicadores 3 960 488 y 677 IPRESS |
| Idempotencia | La segunda ejecución registra cero nuevas altas en IPRESS, morbilidad y DW |
| Modelo dimensional | Seis dimensiones: periodo, ubicación, diagnóstico, grupo etario, indicador e IPRESS |
| MongoDB | 12 documentos provinciales; autenticación verificada; CRUD 1/1/1/1; documento original conservado |
| Respaldo | FULL y diferencial verificados; restauración ONLINE; DBCC CHECKDB sin errores |
| Índice | Mediana de 32.358 ms a 14.960 ms; lecturas lógicas del plan de 11 345 a 281 |
| SQL Server vs Spark | 26 grupos comparados con igualdad exacta; mediana SQL Server 54.932 ms y Spark 284.092 ms en el entorno local |
| Dashboard | 2 160 grupos año–ubigeo conciliados y cuatro KPI sanitarios validados |

En esta prueba local, SQL Server tuvo menor mediana que Spark para la agregación medida. El resultado no demuestra que Spark sea más rápido para este volumen; permite documentar la comparación en las condiciones concretas del laboratorio. La ejecución Spark se realizó en modo local y no en un clúster distribuido.

Los cuatro KPI sanitarios del panel son conteos acumulados del periodo 2000–2025:

- Neumonía en menores de 5 años: **32 855**.
- Neumonía en personas de 60 años a más: **17 600**.
- Hospitalizaciones en menores de 5 años: **10 921**.
- Defunciones en personas de 60 años a más: **2 694**.

Son conteos de notificaciones del conjunto de vigilancia, **no tasas ni personas únicas**. La fuente, fórmula, responsable de actualización y controles de calidad están en **BI/metadatos_kpi.md** y **Evidencias/kpis.json**.

## 7. Estructura del repositorio

| Carpeta / archivo | Contenido |
|---|---|
| Datos/ | Extractos regionales, catálogo de indicadores y manifiesto de fuentes |
| SQL/ | Esquema, automatización, roles, respaldo, índice y demostración |
| DW/ | Modelo dimensional y proceso de carga |
| NoSQL/ | Script MongoDB CRUD |
| BigData/ | Notebook PySpark, consulta SQL comparable y conciliación |
| BI/ | PBIX, panel HTML, plantilla, exportación, metadatos KPI y OLAP |
| Evidencias/ | Resultados JSON, planes SQL y capturas organizadas por componente |
| herramientas/ | Preparación de fuentes y reproducción de SQL Server |
| docs/ | Informe final, declaración de uso de IA, guion de sustentación y modelo dimensional |
| requirements.txt | Dependencias Python |

## 8. Documentos y evidencias para la entrega

- [Informe final DataSalud CIIN1021P EF](docs/DataSalud_CIIN1021P_EF.pdf)
- [Declaración de uso de IA UPN](docs/Declaracion_IA_UPN.pdf)
- [Guion de sustentación en PDF](docs/Guion_sustentacion.pdf)
- [Guion y plan de demostración en Markdown](docs/sustentacion.md)
- [Índice de evidencias](Evidencias/indice_evidencias.md)
- [Capturas del avance](Evidencias/capturas_del_avance.pdf)

La matriz de evidencias identifica qué artefacto respalda cada bloque y advierte cuándo una captura corresponde a un prototipo anterior o cuándo debe prevalecer el resultado reproducible.
