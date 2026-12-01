SELECT Anio AS anio, Departamento AS departamento, COUNT_BIG(*) AS filas, SUM(Casos) AS suma
FROM dbo.Morbilidad
GROUP BY Anio, Departamento
ORDER BY Anio, Departamento;
