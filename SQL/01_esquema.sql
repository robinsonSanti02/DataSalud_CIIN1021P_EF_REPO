IF DB_ID(N'DataSalud_EF') IS NULL EXEC(N'CREATE DATABASE DataSalud_EF');
GO
USE DataSalud_EF;
GO
IF SCHEMA_ID(N'stg') IS NULL EXEC(N'CREATE SCHEMA stg');
IF SCHEMA_ID(N'dw') IS NULL EXEC(N'CREATE SCHEMA dw');
GO
-- El aislado de la EF permite reproducir la carga sin tocar la base del equipo.
IF OBJECT_ID('dbo.Fuente','U') IS NULL
CREATE TABLE dbo.Fuente(Archivo varchar(50) PRIMARY KEY, SHA256 char(64) NOT NULL,
    Filas int NOT NULL, Importado datetime2 NOT NULL DEFAULT SYSUTCDATETIME());
IF OBJECT_ID('stg.IRA','U') IS NULL
CREATE TABLE stg.IRA(Departamento nvarchar(80), Provincia nvarchar(100), Distrito nvarchar(150),
    Anio varchar(12), Semana varchar(12), SubRegNt varchar(12), Ubigeo varchar(12),
    ira_no_neumonia varchar(20), neumonias_men5 varchar(20), neumonias_60mas varchar(20),
    hospitalizados_men5 varchar(20), hospitalizados_60mas varchar(20),
    defunciones_men5 varchar(20), defunciones_60mas varchar(20));
IF OBJECT_ID('stg.IPRESS','U') IS NULL
CREATE TABLE stg.IPRESS(Codigo varchar(30), Nombre nvarchar(400), Departamento nvarchar(80),
    Provincia nvarchar(100), Distrito nvarchar(150), Ubigeo varchar(12), Categoria nvarchar(80), Estado nvarchar(80));
IF OBJECT_ID('dbo.IPRESS','U') IS NULL
CREATE TABLE dbo.IPRESS(Codigo varchar(30) PRIMARY KEY, Nombre nvarchar(400) NOT NULL,
    Departamento nvarchar(80) NOT NULL, Provincia nvarchar(100) NOT NULL, Distrito nvarchar(150) NOT NULL,
    Ubigeo char(6) NOT NULL, Categoria nvarchar(80), Estado nvarchar(80));
IF OBJECT_ID('dbo.Morbilidad','U') IS NULL
CREATE TABLE dbo.Morbilidad(Ubigeo char(6) NOT NULL, Anio smallint NOT NULL, Semana tinyint NOT NULL,
    SubRegNt varchar(12) NOT NULL, Indicador varchar(30) NOT NULL, Departamento nvarchar(80) NOT NULL,
    Provincia nvarchar(100) NOT NULL, Distrito nvarchar(150) NOT NULL, Casos bigint NOT NULL,
    CONSTRAINT PK_Morbilidad PRIMARY KEY(Ubigeo,Anio,Semana,SubRegNt,Indicador));
IF OBJECT_ID('dbo.LogAuditoria','U') IS NULL
CREATE TABLE dbo.LogAuditoria(Id bigint IDENTITY PRIMARY KEY, FechaUTC datetime2 NOT NULL DEFAULT SYSUTCDATETIME(),
    Usuario sysname NOT NULL DEFAULT USER_NAME(), Tabla sysname NOT NULL, Operacion varchar(16) NOT NULL,
    Clave nvarchar(100), Filas bigint NOT NULL);
IF OBJECT_ID('dbo.LogCarga','U') IS NULL
CREATE TABLE dbo.LogCarga(Id bigint IDENTITY PRIMARY KEY, FechaUTC datetime2 NOT NULL DEFAULT SYSUTCDATETIME(),
    Proceso sysname NOT NULL, Estado varchar(12) NOT NULL, Leidas bigint NULL, Insertadas bigint NULL,
    Detalle nvarchar(2048) NULL);
IF OBJECT_ID('dbo.CatalogoIndicador','U') IS NULL
CREATE TABLE dbo.CatalogoIndicador(Codigo varchar(30) PRIMARY KEY, Etiqueta nvarchar(100) NOT NULL,
    Diagnostico nvarchar(50) NOT NULL, GrupoEtario nvarchar(50) NOT NULL);
GO
