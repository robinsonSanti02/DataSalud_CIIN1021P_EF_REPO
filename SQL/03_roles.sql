USE DataSalud_EF;
GO
-- Los tres usuarios sin login permiten probar segregación sin distribuir credenciales.
IF DATABASE_PRINCIPAL_ID('rol_administrador') IS NULL CREATE ROLE rol_administrador;
IF DATABASE_PRINCIPAL_ID('rol_analista') IS NULL CREATE ROLE rol_analista;
IF DATABASE_PRINCIPAL_ID('rol_auditor') IS NULL CREATE ROLE rol_auditor;
IF DATABASE_PRINCIPAL_ID('prueba_admin') IS NULL CREATE USER prueba_admin WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID('prueba_analista') IS NULL CREATE USER prueba_analista WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID('prueba_auditor') IS NULL CREATE USER prueba_auditor WITHOUT LOGIN;
IF IS_ROLEMEMBER('rol_administrador','prueba_admin')=0 ALTER ROLE rol_administrador ADD MEMBER prueba_admin;
IF IS_ROLEMEMBER('rol_analista','prueba_analista')=0 ALTER ROLE rol_analista ADD MEMBER prueba_analista;
IF IS_ROLEMEMBER('rol_auditor','prueba_auditor')=0 ALTER ROLE rol_auditor ADD MEMBER prueba_auditor;
GRANT EXECUTE ON dbo.usp_CargarIPRESS TO rol_administrador;
GRANT EXECUTE ON dbo.usp_CargarMorbilidad TO rol_administrador;
GRANT EXECUTE ON dw.usp_CargarDataWarehouse TO rol_administrador;
GRANT SELECT ON dbo.LogCarga TO rol_administrador;
DENY DELETE ON dbo.LogAuditoria TO rol_administrador;
GRANT SELECT ON dw.vMorbilidad TO rol_analista;
GRANT SELECT ON dw.FactIPRESS TO rol_analista;
DENY UPDATE ON dbo.Morbilidad TO rol_analista;
GRANT SELECT ON dbo.LogAuditoria TO rol_auditor;
GRANT SELECT ON dbo.LogCarga TO rol_auditor;
DENY UPDATE,DELETE ON dbo.LogAuditoria TO rol_auditor;
GO
