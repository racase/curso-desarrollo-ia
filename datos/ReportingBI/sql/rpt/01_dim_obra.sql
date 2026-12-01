-- Empresa principal. Catálogo de estados de tools/generate_seed.py.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER VIEW [rpt].[dim_obra]
AS
SELECT
    j.[No_] AS [ObraId],
    j.[Description] AS [ObraNombre],
    j.[Bill-to Customer No_] AS [ClienteId],
    c.[Name] AS [ClienteNombre],
    j.[Status] AS [EstadoCodigo],
    CASE j.[Status]
        WHEN 0 THEN N'Planificación'
        WHEN 2 THEN N'Abierta'
        WHEN 3 THEN N'Terminada'
        ELSE N'Desconocido'
    END AS [EstadoNombre],
    j.[Global Dimension 1 Code] AS [DelegacionCodigo],
    d.[Name] AS [DelegacionNombre],
    j.[Global Dimension 2 Code] AS [TipoObraCodigo],
    t.[Name] AS [TipoObraNombre],
    j.[Person Responsible] AS [JefeObraId],
    r.[Name] AS [JefeObraNombre],
    CONVERT(date, NULLIF(j.[Creation Date], CONVERT(datetime, '17530101', 112))) AS [FechaCreacion],
    CONVERT(date, NULLIF(j.[Starting Date], CONVERT(datetime, '17530101', 112))) AS [FechaInicio],
    CONVERT(date, NULLIF(j.[Ending Date], CONVERT(datetime, '17530101', 112))) AS [FechaFinPlanificada]
FROM [dbo].[CONSTRUCTORA DEMO$Job] AS j
LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Customer] AS c ON c.[No_] = j.[Bill-to Customer No_]
LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Dimension Value] AS d
    ON d.[Dimension Code] = N'DELEGACION' AND d.[Code] = j.[Global Dimension 1 Code]
LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Dimension Value] AS t
    ON t.[Dimension Code] = N'TIPOOBRA' AND t.[Code] = j.[Global Dimension 2 Code]
LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Resource] AS r ON r.[No_] = j.[Person Responsible];
GO
