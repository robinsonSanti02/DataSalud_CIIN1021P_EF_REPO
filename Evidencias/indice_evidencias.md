# Índice de evidencias del proyecto DataSalud Perú

Este índice separa las capturas históricas del prototipo de las pruebas reproducibles de la versión final.

| Bloque / rúbrica | Capturas o salida | Qué acredita | Alcance y cautela |
|---|---|---|---|
| 1.2 Automatización SQL | `Capturas/SQL_Server/01_objetos_y_carga.png` a `03_resumen_indicadores.png`; `Evidencias/objetos_y_roles.json`; `SQL/02_automatizacion.sql`; `SQL/06_demostracion.sql` | Objetos SQL, ejecución de procedimientos, triggers y bitácora de cambios | Las capturas son del entorno de trabajo; la salida JSON y los scripts son la evidencia reproducible. |
| 1.3 Seguridad y roles | `Capturas/SQL_Server/04_roles.png` a `06_matriz_permisos.png`; `SQL/03_roles.sql`; `Evidencias/objetos_y_roles.json` | Roles, permisos permitidos/denegados y prueba con `EXECUTE AS USER` | Las pruebas se hicieron con usuarios de prueba sin login; no equivalen a un despliegue productivo. |
| 1.3 Respaldo y restauración | `Capturas/SQL_Server/07_backup_full.png` a `09_restauracion_online.png`; `SQL/04_respaldo.sql`; `Evidencias/restauracion.json` | FULL, diferencial, restauración y verificación de integridad | Las rutas de respaldo corresponden al entorno local de reproducción. |
| 1.3 Rendimiento | `Capturas/SQL_Server/10_plan_y_metricas_consulta.png` y `11_plan_ejecucion.png`; `Evidencias/indice.json`; `Evidencias/planes/` | Comparación antes/después del índice y planes de ejecución | Las capturas PNG son de una consulta exploratoria anterior. Los valores finales reproducibles son los del JSON y los `.sqlplan`, citados en el informe. |
| 1.4 MongoDB | `Capturas/MongoDB_prototipo/`; `NoSQL/crud_minsa.py`; `Evidencias/mongodb_crud.json` | Capturas del prototipo CRUD inicial y prueba final con resúmenes provinciales | Las capturas rotuladas DEMO muestran la prueba inicial sin control de acceso. El script actual exige una conexión autenticada y registra el estado en JSON; la salida JSON existente es anterior a esa comprobación y debe regenerarse. No se debe afirmar autenticación hasta obtener `autenticacion_verificada: true`. |
| 1.5 DW y ETL | `Capturas/Data_Warehouse_ETL/`; `DW/01_dimensional.sql`; `Evidencias/etl.json` | Modelo de dimensiones/hechos, staging y resultados de carga | Los conteos finales y la idempotencia se verifican en `etl.json`. |
| 1.6 BI y OLAP | `Capturas/Power_BI/`; `Evidencias/panel_regional.png`; `Evidencias/panel_neumonia.png`; `BI/Panel_DataSalud.html`; `Evidencias/olap.json`; `Evidencias/kpis.json` | PBIX original, visualizaciones y previsualizaciones de cuatro KPI sanitarios | Las imágenes `panel_*` son previsualizaciones estáticas; el HTML es la versión interactiva. El PBIX conserva tarjetas originales cuyo total transversal es una suma de medidas, no pacientes únicos. |
| 1.7 Spark | `BigData/analisis.ipynb`; `Evidencias/spark.json`; `Evidencias/sql.json`; `Evidencias/comparacion.json` | Notebook ejecutado, agregación y comparación SQL Server/Spark | No se presenta una captura de pantalla inventada; se conserva la salida ejecutada y conciliada. |

## Nota de integridad

No se mezclan capturas del prototipo MongoDB sin autenticación con una prueba final que aún no registra ese estado. Tampoco se presentan las métricas exploratorias antiguas de SSMS como si fueran las métricas finales del índice. Los resultados finales se deben leer desde los archivos JSON y planes SQL indicados.
