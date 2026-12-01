# Diccionario de indicadores y gobernanza

**Fuente:** Ministerio de Salud del Perú, dataset de vigilancia epidemiológica IRA, serie 2000–2025. Los cálculos se reproducen desde `Datos/ira_region.csv` y se concilian con `dw.vMorbilidad`.

**Responsable de actualización para todos los indicadores:** analista de datos de DIRESA La Libertad, después de cada carga ETL conciliada. El administrador ejecuta el ETL y el auditor revisa los conteos y bitácoras.

| KPI sanitario | Código | Fórmula | Acumulado 2000–2025 | Criterio de calidad |
| --- | --- | --- | ---: | --- |
| Neumonía en menores de 5 años | `neumonias_men5` | `SUM(Casos)` filtrando el código del indicador | 32 855 | Valor entero no negativo; clave territorial-temporal validada; comparar solo con la misma definición y periodo. |
| Neumonía en personas de 60 años a más | `neumonias_60mas` | `SUM(Casos)` filtrando el código del indicador | 17 600 | Valor entero no negativo; grupo etario explícito; no interpretar como personas únicas. |
| Hospitalizaciones en menores de 5 años | `hospitalizados_men5` | `SUM(Casos)` filtrando el código del indicador | 10 921 | Valor entero no negativo; indicador separado de neumonía; puede corresponder a episodios ya notificados. |
| Defunciones en personas de 60 años a más | `defunciones_60mas` | `SUM(Casos)` filtrando el código del indicador | 2 694 | Valor entero no negativo; no calcular tasa sin denominador poblacional y cobertura. |

## Catálogo completo de medidas

| Medida | Código | Fórmula | Acumulado 2000–2025 |
| --- | --- | --- | ---: |
| IRA sin neumonía | `ira_no_neumonia` | `SUM(Casos)` por código | 3 887 887 |
| Neumonía en menores de 5 años | `neumonias_men5` | `SUM(Casos)` por código | 32 855 |
| Neumonía en personas de 60 años a más | `neumonias_60mas` | `SUM(Casos)` por código | 17 600 |
| Hospitalizaciones en menores de 5 años | `hospitalizados_men5` | `SUM(Casos)` por código | 10 921 |
| Hospitalizaciones en personas de 60 años a más | `hospitalizados_60mas` | `SUM(Casos)` por código | 8 135 |
| Defunciones en menores de 5 años | `defunciones_men5` | `SUM(Casos)` por código | 396 |
| Defunciones en personas de 60 años a más | `defunciones_60mas` | `SUM(Casos)` por código | 2 694 |

## Indicadores operativos complementarios

- **Filas analíticas:** `COUNT_BIG(*)` de `dw.FactMorbilidad`, sujeto a los filtros aplicados.
- **IPRESS del territorio:** conteo de códigos únicos del catálogo asociado al ubigeo seleccionado. No equivale a capacidad hospitalaria ni a camas disponibles.
- **Años observados:** `COUNT(DISTINCT Anio)` en el conjunto filtrado.
- **Indicadores activos:** `COUNT(DISTINCT Codigo)` en el conjunto filtrado.

Los KPI sanitarios se recalculan al filtrar año, provincia o distrito. Los valores son conteos de episodios/notificaciones; no son tasas ni personas únicas. La suma transversal de siete medidas (3 960 488) es un control aritmético y puede incluir eventos relacionados, por lo que no debe rotularse como «pacientes atendidos». Para comparar riesgos se requieren denominadores poblacionales compatibles y cobertura de notificación.
