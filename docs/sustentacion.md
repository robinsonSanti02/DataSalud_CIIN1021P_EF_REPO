# Sustentación de DataSalud Perú

## Equipo y docente

- **Robinson Santisteban**
- **Diego Yzarra**
- **Jazmin Canchari**

**Docente:** Hugo Alejandro Mamanchura Lima.

Duración propuesta: 15 minutos y 5 de preguntas. Reparto sugerido para el ensayo. Cada integrante prepara dos bloques y dos decisiones técnicas con una alternativa descartada. Abrir el panel y SQL Server con la base DataSalud_EF desplegada antes de empezar.

| Tiempo | Integrante | Demostración y frase de apoyo |
| --- | --- | --- |
| 0–2 min | Robinson Santisteban | Mostrar los dos archivos fuente. «La DIRESA necesita distinguir qué se notificó, dónde y cuándo. Con el código de subregión recuperamos las 106 945 claves originales. Si lo quitamos solo quedan 104 436 combinaciones». |
| 2–5 min | Robinson Santisteban | En SSMS ejecutar los dos primeros bloques de SQL/06_demostracion.sql. Explicar cero altas al repetir y las tres filas de auditoría. Cerrar con 748 615 hechos y 677 IPRESS. |
| 5–8 min | Jazmin Canchari | Ejecutar el tercer bloque. El analista consulta el DW y recibe error 229 al intentar modificar morbilidad. Mostrar la cadena FULL y DIFFERENTIAL y la restauración ONLINE con DBCC CHECKDB. Explicar quién se perjudica si un reporte se altera o deja de estar disponible. |
| 8–11 min | Diego Yzarra | Abrir BI/Panel_DataSalud.html. Presentar los cuatro KPI sanitarios: neumonía en menores de 5 años (32 855), neumonía en personas de 60 años a más (17 600), hospitalizaciones en menores de 5 años (10 921) y defunciones en personas de 60 años a más (2 694). Después elegir neumonía en menores de cinco años y desagregar a provincia/distrito de Trujillo: 32 855, 16 257 y 9 569; en 2024, 71. Aclarar que son conteos de notificaciones, no tasas ni personas únicas. |
| 11–13 min | Diego Yzarra y Jazmin Canchari | Abrir BigData/analisis.ipynb y Evidencias/comparacion.json. Demostrar igualdad de los 26 grupos. SQL Server y Spark midieron la misma consulta con una corrida de calentamiento y cinco repeticiones. Explicar el alcance local. |
| 13–15 min | Equipo | Justificar el modelo Kimball y el uso restringido de MongoDB. Mostrar un documento provincial real. Cerrar con la decisión de conservar los campos IPRESS desconocidos y el resguardo de celdas pequeñas al escalar. |
| 15–20 min | Equipo | Responder con la decisión, un dato de la prueba, una alternativa descartada y la condición que haría reconsiderarla. |

## Preguntas para ensayar

1. ¿Qué pasa si se elimina SubRegNt? Se confunden notificaciones de diferentes subregiones para el mismo distrito, año y semana. La diferencia cuantificada es de 2 509 filas de origen.
2. ¿Por qué guardar la auditoría en la base? Captura cambios hechos desde clientes distintos. La validación de interfaz mejora la interacción, pero cada aplicación puede omitirla. La prueba INSERT, UPDATE y DELETE lo demuestra.
3. ¿Qué se comprobó en seguridad? Un permiso permitido y uno denegado para cada uno de los tres roles, además de una restauración completa con recuento y control de integridad.
4. ¿Qué hizo el índice? La consulta de 2025 pasó de lectura del índice agrupado a búsqueda por año. Las lecturas lógicas pasaron de 11 345 a 281 en la prueba reproducible.
5. ¿Por qué Kimball? Primero entrega un datamart por proceso y reduce la complejidad de consulta para BI; Inmon sería preferible con varios dominios y necesidad de integración corporativa normalizada. La decisión se basa en tiempo de entrega y simplicidad de consulta, no en afirmar que una metodología sea universalmente superior.
6. ¿Qué diferencia hay entre el distrito y la provincia de Trujillo? El distrito está contenido en la provincia. Comparar 9 569 con 16 257 ejemplifica una jerarquía, y sumarlos duplicaría observaciones.
7. ¿Cuál motor fue más rápido? En este equipo, con la relación ya preparada, SQL Server obtuvo una mediana de 54,932 ms y Spark 284,092 ms. Cinco corridas locales no determinan el punto de cruce de un clúster.
8. ¿Qué información dejarían de publicar? Para una difusión externa regional o nacional, agruparíamos periodos y territorios y revisaríamos las celdas pequeñas con la autoridad sanitaria. Sustituir por cero los datos de camas ausentes distorsionaría la distribución de recursos.


## Reparto de defensa individual

| Integrante | Bloques que debe dominar | Decisiones y alternativas que debe justificar |
| --- | --- | --- |
| Robinson Santisteban | Fuentes, automatización SQL y ETL/DW | Reglas en base de datos frente a validación solo en aplicación; clave con SubRegNt frente a omitir subregión; Kimball frente a Inmon. |
| Jazmin Canchari | Seguridad, respaldos y MongoDB | Roles diferenciados frente a permisos amplios; FULL + diferencial frente a copia única; MongoDB con usuario autenticado para resúmenes frente a una instancia sin control de acceso; demostrar `connectionStatus` y no exponer credenciales. |
| Diego Yzarra | Dashboard, OLAP y Spark | KPI por indicador frente a suma transversal; filtros y drill-down frente a tablas estáticas; SQL Server frente a Spark según volumen y latencia. |

## Tres decisiones con métricas para comunicar

1. **Integridad:** la segunda carga ETL insertó cero filas nuevas; la clave conserva subregión y evita colapsar 2 509 combinaciones de origen.
2. **Rendimiento:** las lecturas lógicas de la consulta indexada pasaron de 11 345 a 281; la mediana local pasó de 32,358 ms a 14,960 ms en esa prueba.
3. **Escalabilidad:** SQL Server y Spark coincidieron en los 26 grupos; las medianas fueron 54,932 ms y 284,092 ms, respectivamente. No se afirma un punto de cruce sin pruebas con volúmenes mayores.

Los cuatro KPI sanitarios principales del panel son conteos acumulados 2000–2025: neumonía en menores de 5 años (32 855), neumonía en personas de 60 años a más (17 600), hospitalizaciones en menores de 5 años (10 921) y defunciones en personas de 60 años a más (2 694). No son tasas ni personas únicas.
