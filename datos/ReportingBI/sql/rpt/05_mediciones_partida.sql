-- Histórico acumulado hasta el corte. No sumar avances ni reducir a una sola fila.
-- Última medición a un cierre: ordenar FechaMedicion DESC, MedicionId DESC.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER VIEW [rpt].[mediciones_partida]
AS
SELECT
    g.[Entry No_] AS [MedicionId],
    CONCAT(LEN(g.[Job No_]), N':', g.[Job No_], g.[Job Task No_]) AS [PartidaId],
    g.[Job No_] AS [ObraId],
    g.[Job Task No_] AS [PartidaCodigo],
    CONVERT(date, NULLIF(g.[Measurement Date], CONVERT(datetime, '17530101', 112))) AS [FechaMedicion],
    g.[Completion _] AS [AvancePorcentaje],
    CAST(g.[Completion _] / CAST(100 AS decimal(3,0)) AS decimal(28,20)) AS [AvanceFraccion],
    g.[Measured By] AS [MedidoPorId],
    CAST(CASE WHEN g.[Completion _] BETWEEN 0 AND 100 THEN 1 ELSE 0 END AS bit) AS [AvanceValido]
FROM [dbo].[CONSTRUCTORA DEMO$Job Progress Entry] AS g
WHERE g.[Measurement Date] < CONVERT(datetime, '20261101', 112);
GO
