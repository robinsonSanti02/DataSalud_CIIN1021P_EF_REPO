USE DataSalud_EF;
GO
-- El año encabeza el índice por ser el predicado de la consulta crítica.
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.Morbilidad') AND name='IX_Morbilidad_Anio_Indicador')
CREATE NONCLUSTERED INDEX IX_Morbilidad_Anio_Indicador ON dbo.Morbilidad(Anio,Indicador) INCLUDE(Casos,Departamento);
GO
