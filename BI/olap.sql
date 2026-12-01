USE DataSalud_EF;
GO
SELECT Anio, SUM(Casos) NeumoniasMenores5, COUNT_BIG(*) Filas
FROM dw.vMorbilidad WHERE Indicador='neumonias_men5'
GROUP BY Anio ORDER BY Anio;
SELECT Provincia, Distrito, SUM(Casos) NeumoniasMenores5
FROM dw.vMorbilidad WHERE Indicador='neumonias_men5'
GROUP BY ROLLUP(Provincia,Distrito) ORDER BY Provincia,Distrito;
GO
