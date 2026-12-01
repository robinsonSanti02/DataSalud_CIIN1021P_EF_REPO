USE master;
GO
-- Cada simulacro crea archivos y una base de prueba con un sufijo propio.
DECLARE @dir nvarchar(4000)=CONVERT(nvarchar(4000),SERVERPROPERTY('InstanceDefaultBackupPath')),
    @data nvarchar(4000)=CONVERT(nvarchar(4000),SERVERPROPERTY('InstanceDefaultDataPath')),
    @log nvarchar(4000)=CONVERT(nvarchar(4000),SERVERPROPERTY('InstanceDefaultLogPath'));
DECLARE @sep nchar(1)=CASE WHEN LEFT(@data,1)=N'/' THEN N'/' ELSE N'\' END;
IF @dir IS NULL SET @dir=@data;
IF RIGHT(@dir,1) NOT IN ('/','\') SET @dir+=@sep;
IF RIGHT(@data,1) NOT IN ('/','\') SET @data+=@sep;
IF RIGHT(@log,1) NOT IN ('/','\') SET @log+=@sep;
DECLARE @id varchar(32)=REPLACE(CONVERT(varchar(36),NEWID()),'-','');
DECLARE @rest sysname=CONCAT('DataSalud_EF_Prueba_',@id),
    @full nvarchar(4000)=CONCAT(@dir,'EF_',@id,'_full.bak'),
    @dif nvarchar(4000)=CONCAT(@dir,'EF_',@id,'_diff.bak');
DECLARE @mdf nvarchar(4000)=CONCAT(@data,@rest,'.mdf'),@ldf nvarchar(4000)=CONCAT(@log,@rest,'.ldf');
BACKUP DATABASE DataSalud_EF TO DISK=@full WITH CHECKSUM;
BACKUP DATABASE DataSalud_EF TO DISK=@dif WITH DIFFERENTIAL,CHECKSUM;
RESTORE VERIFYONLY FROM DISK=@full WITH CHECKSUM;
RESTORE VERIFYONLY FROM DISK=@dif WITH CHECKSUM;
RESTORE DATABASE @rest FROM DISK=@full WITH MOVE N'DataSalud_EF' TO @mdf,
    MOVE N'DataSalud_EF_log' TO @ldf,NORECOVERY,CHECKSUM;
RESTORE DATABASE @rest FROM DISK=@dif WITH RECOVERY,CHECKSUM;
DECLARE @q nvarchar(max)=N'DBCC CHECKDB('+QUOTENAME(@rest)+N') WITH NO_INFOMSGS; '
    +N'SELECT DB_NAME(database_id) Base,state_desc Estado,'
    +N'(SELECT COUNT_BIG(*) FROM '+QUOTENAME(@rest)+N'.dw.FactMorbilidad) FilasMorbilidad,'
    +N'(SELECT SUM(Casos) FROM '+QUOTENAME(@rest)+N'.dw.FactMorbilidad) Suma,'
    +N'(SELECT COUNT_BIG(*) FROM '+QUOTENAME(@rest)+N'.dw.FactIPRESS) IPRESS '
    +N'FROM sys.databases WHERE name=@nombre;';
EXEC sys.sp_executesql @q,N'@nombre sysname',@nombre=@rest;
GO
