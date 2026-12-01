USE DataSalud_EF;
GO
-- Las dimensiones comparten territorio y calendario. La subregión conserva el grano original.
IF OBJECT_ID('dw.DimUbicacion','U') IS NULL
CREATE TABLE dw.DimUbicacion(UbicacionKey int IDENTITY PRIMARY KEY, Ubigeo char(6) UNIQUE NOT NULL,
    Departamento nvarchar(80) NOT NULL, Provincia nvarchar(100) NOT NULL, Distrito nvarchar(150) NOT NULL);
IF OBJECT_ID('dw.DimPeriodo','U') IS NULL
CREATE TABLE dw.DimPeriodo(PeriodoKey int IDENTITY PRIMARY KEY, Anio smallint NOT NULL, Semana tinyint NOT NULL, UNIQUE(Anio,Semana));
IF OBJECT_ID('dw.DimDiagnostico','U') IS NULL
CREATE TABLE dw.DimDiagnostico(DiagnosticoKey int IDENTITY PRIMARY KEY, Diagnostico nvarchar(50) UNIQUE NOT NULL);
IF OBJECT_ID('dw.DimGrupoEtario','U') IS NULL
CREATE TABLE dw.DimGrupoEtario(GrupoEtarioKey int IDENTITY PRIMARY KEY, GrupoEtario nvarchar(50) UNIQUE NOT NULL);
IF OBJECT_ID('dw.DimIndicador','U') IS NULL
CREATE TABLE dw.DimIndicador(IndicadorKey int IDENTITY PRIMARY KEY, Codigo varchar(30) UNIQUE NOT NULL, Etiqueta nvarchar(100) NOT NULL);
IF OBJECT_ID('dw.DimIPRESS','U') IS NULL
CREATE TABLE dw.DimIPRESS(IPRESSKey int IDENTITY PRIMARY KEY,Codigo varchar(30) UNIQUE NOT NULL,Nombre nvarchar(400) NOT NULL,
    UbicacionKey int NOT NULL REFERENCES dw.DimUbicacion(UbicacionKey),Categoria nvarchar(80),Estado nvarchar(80));
IF OBJECT_ID('dw.FactMorbilidad','U') IS NULL
CREATE TABLE dw.FactMorbilidad(UbicacionKey int NOT NULL REFERENCES dw.DimUbicacion(UbicacionKey),
    PeriodoKey int NOT NULL REFERENCES dw.DimPeriodo(PeriodoKey),SubRegNt varchar(12) NOT NULL,
    IndicadorKey int NOT NULL REFERENCES dw.DimIndicador(IndicadorKey),
    DiagnosticoKey int NOT NULL REFERENCES dw.DimDiagnostico(DiagnosticoKey),
    GrupoEtarioKey int NOT NULL REFERENCES dw.DimGrupoEtario(GrupoEtarioKey),Casos bigint NOT NULL CHECK(Casos>=0),
    PRIMARY KEY(UbicacionKey,PeriodoKey,SubRegNt,IndicadorKey));
IF OBJECT_ID('dw.FactIPRESS','U') IS NULL
CREATE TABLE dw.FactIPRESS(IPRESSKey int PRIMARY KEY REFERENCES dw.DimIPRESS(IPRESSKey),Establecimientos tinyint NOT NULL CHECK(Establecimientos=1));
GO
CREATE OR ALTER PROCEDURE dw.usp_CargarDataWarehouse AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @propia bit=CASE WHEN @@TRANCOUNT=0 THEN 1 ELSE 0 END,@bloqueo int,@morbilidad bigint,@ipress bigint,@leidas bigint;
    BEGIN TRY
        IF @propia=1 BEGIN TRANSACTION; ELSE SAVE TRANSACTION carga_dw;
        EXEC @bloqueo=sys.sp_getapplock @Resource='EF_DW',@LockMode='Exclusive',@LockOwner='Transaction';
        IF @bloqueo<0 THROW 51008,N'No se pudo reservar el almacén.',1;
        SELECT @leidas=COUNT_BIG(*) FROM dbo.Morbilidad;
        SELECT Ubigeo,Departamento,Provincia,Distrito INTO #geo FROM dbo.Morbilidad GROUP BY Ubigeo,Departamento,Provincia,Distrito
        UNION SELECT Ubigeo,Departamento,Provincia,Distrito FROM dbo.IPRESS;
        IF EXISTS(SELECT Ubigeo FROM #geo GROUP BY Ubigeo HAVING COUNT(*)>1) THROW 51009,N'Ubigeo ambiguo en las fuentes.',1;
        INSERT dw.DimUbicacion(Ubigeo,Departamento,Provincia,Distrito)
        SELECT Ubigeo,Departamento,Provincia,Distrito FROM #geo s WHERE NOT EXISTS(SELECT 1 FROM dw.DimUbicacion d WHERE d.Ubigeo=s.Ubigeo);
        INSERT dw.DimPeriodo(Anio,Semana)
        SELECT DISTINCT s.Anio,s.Semana FROM dbo.Morbilidad s WHERE NOT EXISTS(SELECT 1 FROM dw.DimPeriodo d WHERE d.Anio=s.Anio AND d.Semana=s.Semana);
        INSERT dw.DimDiagnostico(Diagnostico)
        SELECT DISTINCT Diagnostico FROM dbo.CatalogoIndicador s WHERE NOT EXISTS(SELECT 1 FROM dw.DimDiagnostico d WHERE s.Diagnostico=d.Diagnostico);
        INSERT dw.DimGrupoEtario(GrupoEtario)
        SELECT DISTINCT GrupoEtario FROM dbo.CatalogoIndicador s WHERE NOT EXISTS(SELECT 1 FROM dw.DimGrupoEtario d WHERE s.GrupoEtario=d.GrupoEtario);
        INSERT dw.DimIndicador(Codigo,Etiqueta)
        SELECT Codigo,Etiqueta FROM dbo.CatalogoIndicador s WHERE NOT EXISTS(SELECT 1 FROM dw.DimIndicador d WHERE d.Codigo=s.Codigo);
        INSERT dw.DimIPRESS(Codigo,Nombre,UbicacionKey,Categoria,Estado)
        SELECT s.Codigo,s.Nombre,u.UbicacionKey,s.Categoria,s.Estado FROM dbo.IPRESS s JOIN dw.DimUbicacion u ON u.Ubigeo=s.Ubigeo
        WHERE NOT EXISTS(SELECT 1 FROM dw.DimIPRESS d WHERE d.Codigo=s.Codigo);
        INSERT dw.FactIPRESS(IPRESSKey,Establecimientos)
        SELECT s.IPRESSKey,1 FROM dw.DimIPRESS s WHERE NOT EXISTS(SELECT 1 FROM dw.FactIPRESS d WHERE d.IPRESSKey=s.IPRESSKey);
        SET @ipress=@@ROWCOUNT;
        INSERT dw.FactMorbilidad(UbicacionKey,PeriodoKey,SubRegNt,IndicadorKey,DiagnosticoKey,GrupoEtarioKey,Casos)
        SELECT u.UbicacionKey,p.PeriodoKey,s.SubRegNt,i.IndicadorKey,d.DiagnosticoKey,g.GrupoEtarioKey,s.Casos
        FROM dbo.Morbilidad s JOIN dw.DimUbicacion u ON s.Ubigeo=u.Ubigeo
        JOIN dw.DimPeriodo p ON p.Anio=s.Anio AND p.Semana=s.Semana JOIN dbo.CatalogoIndicador c ON s.Indicador=c.Codigo
        JOIN dw.DimIndicador i ON i.Codigo=c.Codigo JOIN dw.DimDiagnostico d ON d.Diagnostico=c.Diagnostico
        JOIN dw.DimGrupoEtario g ON g.GrupoEtario=c.GrupoEtario
        WHERE NOT EXISTS(SELECT 1 FROM dw.FactMorbilidad f WHERE f.UbicacionKey=u.UbicacionKey AND f.PeriodoKey=p.PeriodoKey
            AND f.SubRegNt=s.SubRegNt AND f.IndicadorKey=i.IndicadorKey);
        SET @morbilidad=@@ROWCOUNT;
        IF @leidas<>(SELECT COUNT_BIG(*) FROM dw.FactMorbilidad)
           OR (SELECT SUM(Casos) FROM dbo.Morbilidad)<>(SELECT SUM(Casos) FROM dw.FactMorbilidad)
           OR (SELECT COUNT(*) FROM dbo.IPRESS)<>(SELECT COUNT(*) FROM dw.FactIPRESS)
            THROW 51010,N'Falló la conciliación entre hechos y origen.',1;
        INSERT dbo.LogCarga(Proceso,Estado,Leidas,Insertadas,Detalle)
        VALUES('DW','CORRECTO',@leidas,@morbilidad,CONCAT('Altas IPRESS: ',@ipress));
        IF @propia=1 COMMIT;
    END TRY
    BEGIN CATCH
        IF @propia=1 AND XACT_STATE()<>0 ROLLBACK;
        ELSE IF @propia=0 AND XACT_STATE()=1 ROLLBACK TRANSACTION carga_dw;
        IF @propia=1 INSERT dbo.LogCarga(Proceso,Estado,Detalle) VALUES('DW','ERROR',ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER VIEW dw.vMorbilidad AS
SELECT p.Anio,p.Semana,u.Departamento,u.Provincia,u.Distrito,u.Ubigeo,f.SubRegNt,i.Codigo Indicador,
    i.Etiqueta,d.Diagnostico,g.GrupoEtario,f.Casos
FROM dw.FactMorbilidad f JOIN dw.DimUbicacion u ON u.UbicacionKey=f.UbicacionKey
JOIN dw.DimPeriodo p ON p.PeriodoKey=f.PeriodoKey JOIN dw.DimIndicador i ON i.IndicadorKey=f.IndicadorKey
JOIN dw.DimDiagnostico d ON d.DiagnosticoKey=f.DiagnosticoKey JOIN dw.DimGrupoEtario g ON g.GrupoEtarioKey=f.GrupoEtarioKey;
GO
