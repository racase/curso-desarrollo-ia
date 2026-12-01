-- Solo lectura de dbo; controles temporales en la sesión. Corte: 2026-10-31.
SET NOCOUNT ON;
IF DB_NAME() <> N'NAVDEMO' OR USER_NAME() <> N'reporting'
    THROW 51000, N'La validación requiere NAVDEMO y el usuario reporting.', 1;

SELECT DB_NAME() AS [Base], USER_NAME() AS [Usuario];

IF EXISTS (
    SELECT 1 FROM [dbo].[CONSTRUCTORA DEMO$Job] AS j
    LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Dimension Value] AS d
      ON d.[Dimension Code] = N'DELEGACION' AND d.[Code] = j.[Global Dimension 1 Code]
    LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Dimension Value] AS t
      ON t.[Dimension Code] = N'TIPOOBRA' AND t.[Code] = j.[Global Dimension 2 Code]
    LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Resource] AS r ON r.[No_] = j.[Person Responsible]
    WHERE d.[Code] IS NULL OR t.[Code] IS NULL OR r.[No_] IS NULL
) THROW 51001, N'Hay referencias de obra sin resolver.', 1;

IF EXISTS (SELECT 1 FROM [dbo].[CONSTRUCTORA DEMO$Job] WHERE [Status] NOT IN (0, 2, 3))
OR EXISTS (SELECT 1 FROM [dbo].[CONSTRUCTORA DEMO$Job Task] WHERE [Job Task Type] NOT IN (0, 3, 4))
OR EXISTS (SELECT 1 FROM [dbo].[CONSTRUCTORA DEMO$Job Planning Line] WHERE [Line Type] NOT IN (0, 1, 2))
OR EXISTS (SELECT 1 FROM [dbo].[CONSTRUCTORA DEMO$Job Ledger Entry] WHERE [Entry Type] NOT IN (0, 1))
    THROW 51002, N'Opción no cubierta por el mapeo de esta demo.', 1;

IF EXISTS (
    SELECT 1 FROM [dbo].[CONSTRUCTORA DEMO$Job Progress Entry]
    WHERE [Completion _] < 0 OR [Completion _] > 100 OR [Measurement Date] = CONVERT(datetime, '17530101', 112)
) THROW 51003, N'Medición con avance o fecha inválidos.', 1;

IF EXISTS (
    SELECT 1 FROM (
        SELECT [Job No_], [Job Task No_] FROM [dbo].[CONSTRUCTORA DEMO$Job Planning Line]
        UNION ALL SELECT [Job No_], [Job Task No_] FROM [dbo].[CONSTRUCTORA DEMO$Job Ledger Entry]
        UNION ALL SELECT [Job No_], [Job Task No_] FROM [dbo].[CONSTRUCTORA DEMO$Job Progress Entry]
    ) AS f
    LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Job Task] AS t
      ON t.[Job No_] = f.[Job No_] AND t.[Job Task No_] = f.[Job Task No_]
    LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Job] AS j ON j.[No_] = f.[Job No_]
    WHERE j.[No_] IS NULL OR t.[Job Task Type] IS NULL OR t.[Job Task Type] <> 0
) THROW 51004, N'Hechos huérfanos o imputados a tareas de estructura.', 1;

-- Cada hecho se agrega independientemente antes de cruzarlo con las partidas.
WITH [Presupuesto] AS (
    SELECT [Job No_], [Job Task No_],
        SUM([Total Cost (LCY)]) AS [PresupuestoCoste],
        SUM(CASE WHEN [Line Type] IN (1, 2) THEN [Line Amount (LCY)] ELSE 0 END) AS [PresupuestoVenta],
        SUM(CASE WHEN [Planning Date] <> CONVERT(datetime, '17530101', 112) THEN [Total Cost (LCY)] ELSE 0 END) AS [BaseCosteMedible],
        SUM(CASE WHEN [Line Type] IN (1, 2) AND [Planning Date] <> CONVERT(datetime, '17530101', 112) THEN [Line Amount (LCY)] ELSE 0 END) AS [BaseVentaMedible]
    FROM [dbo].[CONSTRUCTORA DEMO$Job Planning Line]
    GROUP BY [Job No_], [Job Task No_]
), [Movimientos] AS (
    SELECT [Job No_], [Job Task No_],
        SUM(CASE WHEN [Entry Type] = 0 THEN [Total Cost (LCY)] ELSE 0 END) AS [CosteReal],
        -SUM(CASE WHEN [Entry Type] = 1 THEN [Line Amount (LCY)] ELSE 0 END) AS [Certificado]
    FROM [dbo].[CONSTRUCTORA DEMO$Job Ledger Entry]
    WHERE [Posting Date] < CONVERT(datetime, '20261101', 112)
    GROUP BY [Job No_], [Job Task No_]
)
SELECT t.[Job No_] AS [ObraId], t.[Job Task No_] AS [PartidaCodigo],
    CAST(COALESCE(p.[PresupuestoCoste], 0) AS decimal(19,2)) AS [PresupuestoCoste],
    CAST(COALESCE(p.[PresupuestoVenta], 0) AS decimal(19,2)) AS [PresupuestoVenta],
    CAST(COALESCE(p.[BaseCosteMedible], 0) AS decimal(19,2)) AS [BaseCosteMedible],
    CAST(COALESCE(p.[BaseVentaMedible], 0) AS decimal(19,2)) AS [BaseVentaMedible],
    CAST(COALESCE(m.[CosteReal], 0) AS decimal(19,2)) AS [CosteReal],
    CAST(COALESCE(m.[Certificado], 0) AS decimal(19,2)) AS [Certificado],
    a.[Entry No_] AS [UltimaMedicionId], CONVERT(date, a.[Measurement Date]) AS [FechaMedicion],
    CAST(COALESCE(a.[Completion _], 0) AS decimal(9,4)) AS [AvancePorcentaje],
    CAST(ROUND(CAST(COALESCE(p.[BaseVentaMedible], 0) AS decimal(19,2))
        * CAST(COALESCE(a.[Completion _], 0) AS decimal(9,4)) / 100, 2) AS decimal(19,2)) AS [Produccion]
INTO #NavPartida
FROM [dbo].[CONSTRUCTORA DEMO$Job Task] AS t
LEFT JOIN [Presupuesto] AS p ON p.[Job No_] = t.[Job No_] AND p.[Job Task No_] = t.[Job Task No_]
LEFT JOIN [Movimientos] AS m ON m.[Job No_] = t.[Job No_] AND m.[Job Task No_] = t.[Job Task No_]
OUTER APPLY (
    SELECT TOP (1) [Entry No_], [Measurement Date], [Completion _]
    FROM [dbo].[CONSTRUCTORA DEMO$Job Progress Entry] AS g
    WHERE g.[Job No_] = t.[Job No_] AND g.[Job Task No_] = t.[Job Task No_]
      AND g.[Measurement Date] < CONVERT(datetime, '20261101', 112)
    ORDER BY g.[Measurement Date] DESC, g.[Entry No_] DESC
) AS a
WHERE t.[Job Task Type] = 0;

SELECT * FROM #NavPartida ORDER BY [ObraId], [PartidaCodigo];
SELECT [ObraId], SUM([PresupuestoCoste]) AS [PresupuestoCoste], SUM([PresupuestoVenta]) AS [PresupuestoVenta],
    SUM([CosteReal]) AS [CosteReal], SUM([Certificado]) AS [Certificado], SUM([Produccion]) AS [Produccion],
    SUM([Produccion] - [Certificado]) AS [PendienteCertificar], SUM([Certificado] - [CosteReal]) AS [MargenReal]
FROM #NavPartida GROUP BY [ObraId] ORDER BY [ObraId];
