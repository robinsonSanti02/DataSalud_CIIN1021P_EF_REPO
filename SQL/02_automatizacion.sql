USE DataSalud_EF;
GO
CREATE OR ALTER FUNCTION dbo.fn_AnioValido(@Anio int) RETURNS bit AS
BEGIN
    RETURN CASE WHEN @Anio BETWEEN 1900 AND 2100 THEN 1 ELSE 0 END;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_IPRESS_Auditoria ON dbo.IPRESS AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.LogAuditoria(Tabla,Operacion,Clave,Filas)
    SELECT N'IPRESS',CASE WHEN d.Codigo IS NULL THEN 'INSERT' WHEN i.Codigo IS NULL THEN 'DELETE' ELSE 'UPDATE' END,
        COALESCE(i.Codigo,d.Codigo),1
    FROM inserted i FULL JOIN deleted d ON d.Codigo=i.Codigo;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_Morbilidad_Integridad ON dbo.Morbilidad AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS(SELECT 1 FROM inserted WHERE Casos<0 OR dbo.fn_AnioValido(Anio)=0 OR Semana NOT BETWEEN 1 AND 53)
        THROW 51001,N'Casos, año o semana fuera de dominio.',1;
    IF EXISTS(SELECT 1 FROM inserted i WHERE NOT EXISTS(SELECT 1 FROM dbo.CatalogoIndicador c WHERE c.Codigo=i.Indicador))
        THROW 51002,N'Indicador sin correspondencia en el catálogo.',1;
    INSERT dbo.LogAuditoria(Tabla,Operacion,Filas) SELECT N'Morbilidad','VALIDADO',COUNT_BIG(*) FROM inserted HAVING COUNT_BIG(*)>0;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_CargarIPRESS AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @propia bit=CASE WHEN @@TRANCOUNT=0 THEN 1 ELSE 0 END, @bloqueo int, @altas bigint, @leidas bigint;
    BEGIN TRY
        IF @propia=1 BEGIN TRANSACTION; ELSE SAVE TRANSACTION carga_ipress;
        EXEC @bloqueo=sys.sp_getapplock @Resource='EF_IPRESS',@LockMode='Exclusive',@LockOwner='Transaction';
        IF @bloqueo<0 THROW 51003,N'No se pudo reservar la carga IPRESS.',1;
        SELECT @leidas=COUNT_BIG(*) FROM stg.IPRESS;
        IF EXISTS(SELECT 1 FROM stg.IPRESS WHERE NULLIF(TRIM(Codigo),'') IS NULL OR NULLIF(TRIM(Nombre),'') IS NULL
            OR LEN(COALESCE(Ubigeo,''))<>6 OR Ubigeo LIKE '%[^0-9]%' OR COALESCE(Departamento,'')<>N'LA LIBERTAD')
            THROW 51004,N'IPRESS contiene campos obligatorios inválidos.',1;
        IF EXISTS(SELECT Codigo FROM stg.IPRESS GROUP BY Codigo HAVING COUNT_BIG(*)>1)
            THROW 51005,N'Código IPRESS repetido en staging.',1;
        INSERT dbo.IPRESS(Codigo,Nombre,Departamento,Provincia,Distrito,Ubigeo,Categoria,Estado)
        SELECT TRIM(s.Codigo),TRIM(s.Nombre),s.Departamento,s.Provincia,s.Distrito,s.Ubigeo,NULLIF(s.Categoria,''),NULLIF(s.Estado,'')
        FROM stg.IPRESS s WHERE NOT EXISTS(SELECT 1 FROM dbo.IPRESS d WHERE d.Codigo=s.Codigo);
        SET @altas=@@ROWCOUNT;
        INSERT dbo.LogCarga(Proceso,Estado,Leidas,Insertadas) VALUES('IPRESS','CORRECTO',@leidas,@altas);
        IF @propia=1 COMMIT;
    END TRY
    BEGIN CATCH
        IF @propia=1 AND XACT_STATE()<>0 ROLLBACK;
        ELSE IF @propia=0 AND XACT_STATE()=1 ROLLBACK TRANSACTION carga_ipress;
        IF @propia=1 INSERT dbo.LogCarga(Proceso,Estado,Detalle) VALUES('IPRESS','ERROR',ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_CargarMorbilidad AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @propia bit=CASE WHEN @@TRANCOUNT=0 THEN 1 ELSE 0 END, @bloqueo int, @altas bigint, @leidas bigint;
    BEGIN TRY
        IF @propia=1 BEGIN TRANSACTION; ELSE SAVE TRANSACTION carga_ira;
        EXEC @bloqueo=sys.sp_getapplock @Resource='EF_IRA',@LockMode='Exclusive',@LockOwner='Transaction';
        IF @bloqueo<0 THROW 51006,N'No se pudo reservar la carga IRA.',1;
        SELECT @leidas=COUNT_BIG(*) FROM stg.IRA;
        -- SubRegNt distingue notificaciones que comparten ubigeo, año y semana.
        SELECT s.Ubigeo, TRY_CONVERT(smallint,NULLIF(TRIM(s.Anio),'')) Anio,
            TRY_CONVERT(tinyint,NULLIF(TRIM(s.Semana),'')) Semana, NULLIF(TRIM(s.SubRegNt),'') SubRegNt,
            s.Departamento,s.Provincia,s.Distrito,v.Indicador,TRY_CONVERT(bigint,NULLIF(TRIM(v.Valor),'')) Casos
        INTO #Largo FROM stg.IRA s CROSS APPLY (VALUES
          ('ira_no_neumonia',s.ira_no_neumonia),('neumonias_men5',s.neumonias_men5),('neumonias_60mas',s.neumonias_60mas),
          ('hospitalizados_men5',s.hospitalizados_men5),('hospitalizados_60mas',s.hospitalizados_60mas),
          ('defunciones_men5',s.defunciones_men5),('defunciones_60mas',s.defunciones_60mas)) v(Indicador,Valor);
        IF EXISTS(SELECT 1 FROM #Largo WHERE Casos IS NULL OR Casos<0 OR dbo.fn_AnioValido(Anio)=0
                 OR Semana IS NULL OR Semana NOT BETWEEN 1 AND 53 OR SubRegNt IS NULL OR LEN(COALESCE(Ubigeo,''))<>6
                 OR Ubigeo LIKE '%[^0-9]%' OR COALESCE(Departamento,'')<>N'LA LIBERTAD'
                 OR NULLIF(TRIM(Provincia),'') IS NULL OR NULLIF(TRIM(Distrito),'') IS NULL)
            THROW 51007,N'IRA contiene valores inválidos. Revise la copia de staging.',1;
        CREATE UNIQUE CLUSTERED INDEX UX_Largo ON #Largo(Ubigeo,Anio,Semana,SubRegNt,Indicador);
        INSERT dbo.Morbilidad(Ubigeo,Anio,Semana,SubRegNt,Indicador,Departamento,Provincia,Distrito,Casos)
        SELECT s.Ubigeo,s.Anio,s.Semana,s.SubRegNt,s.Indicador,s.Departamento,s.Provincia,s.Distrito,s.Casos
        FROM #Largo s WHERE NOT EXISTS(SELECT 1 FROM dbo.Morbilidad d WHERE d.Ubigeo=s.Ubigeo AND d.Anio=s.Anio
            AND d.Semana=s.Semana AND d.SubRegNt=s.SubRegNt AND d.Indicador=s.Indicador);
        SET @altas=@@ROWCOUNT;
        INSERT dbo.LogCarga(Proceso,Estado,Leidas,Insertadas) VALUES('MORBILIDAD','CORRECTO',@leidas,@altas);
        IF @propia=1 COMMIT;
    END TRY
    BEGIN CATCH
        IF @propia=1 AND XACT_STATE()<>0 ROLLBACK;
        ELSE IF @propia=0 AND XACT_STATE()=1 ROLLBACK TRANSACTION carga_ira;
        IF @propia=1 INSERT dbo.LogCarga(Proceso,Estado,Detalle) VALUES('MORBILIDAD','ERROR',ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO
