-- Referencia independiente de rpt y DAX: obra × partida × cierre mensual.
-- Ejecutar únicamente con db/query.sh -f. No modifica datos persistentes.
SET NOCOUNT ON;
IF DB_NAME() <> N'NAVDEMO' OR USER_NAME() <> N'reporting'
    THROW 51300, N'Se requiere NAVDEMO/reporting.', 1;

WITH [Meses] AS (
    SELECT CONVERT(date, '20250131', 112) AS [Cierre]
    UNION ALL SELECT EOMONTH(DATEADD(month, 1, [Cierre])) FROM [Meses] WHERE [Cierre] < CONVERT(date, '20261031', 112)
), [Presupuestos] AS (
    SELECT [Job No_], [Job Task No_],
        SUM([Total Cost (LCY)]) AS [BC],
        SUM(CASE WHEN [Line Type] IN (1, 2) THEN [Line Amount (LCY)] ELSE 0 END) AS [BV],
        SUM(CASE WHEN [Planning Date] <> CONVERT(datetime, '17530101', 112) THEN [Total Cost (LCY)] ELSE 0 END) AS [BCM],
        SUM(CASE WHEN [Planning Date] <> CONVERT(datetime, '17530101', 112) AND [Line Type] IN (1, 2) THEN [Line Amount (LCY)] ELSE 0 END) AS [BVM]
    FROM [dbo].[CONSTRUCTORA DEMO$Job Planning Line] GROUP BY [Job No_], [Job Task No_]
)
SELECT t.[Job No_] AS [ObraId], t.[Job Task No_] AS [PartidaCodigo], YEAR(m.[Cierre])*100+MONTH(m.[Cierre]) AS [MesOrden],
    CAST(COALESCE(p.[BC],0) AS decimal(19,2)) AS [BC], CAST(COALESCE(p.[BV],0) AS decimal(19,2)) AS [BV],
    CAST(COALESCE(p.[BCM],0) AS decimal(19,2)) AS [BCM], CAST(COALESCE(p.[BVM],0) AS decimal(19,2)) AS [BVM],
    CAST(COALESCE(g.[Completion _],0) AS decimal(9,4)) AS [AvancePorcentaje],
    CASE WHEN g.[Entry No_] IS NULL THEN 0 ELSE 1 END AS [TieneMedicion],
    CAST(COALESCE(l.[CosteReal],0) AS decimal(19,2)) AS [CosteReal],
    CAST(COALESCE(l.[Certificado],0) AS decimal(19,2)) AS [Certificado]
FROM [dbo].[CONSTRUCTORA DEMO$Job Task] AS t CROSS JOIN [Meses] AS m
LEFT JOIN [Presupuestos] AS p ON p.[Job No_] = t.[Job No_] AND p.[Job Task No_] = t.[Job Task No_]
OUTER APPLY (
    SELECT TOP (1) [Entry No_], [Completion _]
    FROM [dbo].[CONSTRUCTORA DEMO$Job Progress Entry] AS g
    WHERE g.[Job No_] = t.[Job No_] AND g.[Job Task No_] = t.[Job Task No_]
      AND g.[Measurement Date] < DATEADD(day, 1, m.[Cierre])
    ORDER BY g.[Measurement Date] DESC, g.[Entry No_] DESC
) AS g
OUTER APPLY (
    SELECT SUM(CASE WHEN [Entry Type] = 0 THEN [Total Cost (LCY)] ELSE 0 END) AS [CosteReal],
        -SUM(CASE WHEN [Entry Type] = 1 THEN [Line Amount (LCY)] ELSE 0 END) AS [Certificado]
    FROM [dbo].[CONSTRUCTORA DEMO$Job Ledger Entry] AS l
    WHERE l.[Job No_] = t.[Job No_] AND l.[Job Task No_] = t.[Job Task No_]
      AND l.[Posting Date] < DATEADD(day, 1, m.[Cierre])
) AS l
WHERE t.[Job Task Type] = 0
ORDER BY [ObraId], [PartidaCodigo], [MesOrden];
