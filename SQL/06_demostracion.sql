USE DataSalud_EF;
GO
EXEC dbo.usp_CargarIPRESS;
SELECT TOP (1) Proceso, Estado, Leidas, Insertadas FROM dbo.LogCarga WHERE Proceso=N'IPRESS' ORDER BY Id DESC;
SELECT dbo.fn_AnioValido(1899) AS Anio1899, dbo.fn_AnioValido(2000) AS Anio2000;
GO
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.IPRESS(Codigo,Nombre,Departamento,Provincia,Distrito,Ubigeo)
        VALUES('EF-DEMO-VIVO',N'Prueba académica',N'LA LIBERTAD',N'TRUJILLO',N'TRUJILLO','130101');
    UPDATE dbo.IPRESS SET Nombre=N'Prueba actualizada' WHERE Codigo='EF-DEMO-VIVO';
    DELETE FROM dbo.IPRESS WHERE Codigo='EF-DEMO-VIVO';
    SELECT Tabla,Operacion,Clave FROM dbo.LogAuditoria WHERE Clave='EF-DEMO-VIVO' ORDER BY Id;
    ROLLBACK;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK;
    THROW;
END CATCH;
GO
EXECUTE AS USER='prueba_analista';
BEGIN TRY
    SELECT TOP (1) Anio, Indicador, Casos FROM dw.vMorbilidad;
    UPDATE dbo.Morbilidad SET Casos=0 WHERE 1=0;
END TRY
BEGIN CATCH
    SELECT USER_NAME() AS Usuario, ERROR_NUMBER() AS ErrorEsperado, ERROR_MESSAGE() AS Motivo;
END CATCH;
REVERT;
GO
