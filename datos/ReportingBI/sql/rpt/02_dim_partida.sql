-- Grano: obra × partida de registro. Prefijo de longitud evita claves ambiguas.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER VIEW [rpt].[dim_partida]
AS
SELECT
    CONCAT(LEN(t.[Job No_]), N':', t.[Job No_], t.[Job Task No_]) AS [PartidaId],
    t.[Job No_] AS [ObraId],
    t.[Job Task No_] AS [PartidaCodigo],
    t.[Description] AS [PartidaNombre],
    o.[ObraNombre],
    o.[ClienteId],
    o.[ClienteNombre],
    o.[EstadoCodigo],
    o.[EstadoNombre],
    o.[DelegacionCodigo],
    o.[DelegacionNombre],
    o.[TipoObraCodigo],
    o.[TipoObraNombre],
    o.[JefeObraId],
    o.[JefeObraNombre]
FROM [dbo].[CONSTRUCTORA DEMO$Job Task] AS t
LEFT JOIN [rpt].[dim_obra] AS o ON o.[ObraId] = t.[Job No_]
WHERE t.[Job Task Type] = 0;
GO
