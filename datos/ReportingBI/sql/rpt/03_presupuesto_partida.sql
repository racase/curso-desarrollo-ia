-- Presupuesto completo: no recortar por fecha de corte. Conserva indirectos tipo 0.
-- La revisión sin fecha se incluye en presupuesto y se excluye de bases medibles.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER VIEW [rpt].[presupuesto_partida]
AS
SELECT
    CONCAT(LEN(p.[Job No_]), N':', p.[Job No_], p.[Job Task No_]) AS [PartidaId],
    p.[Job No_] AS [ObraId],
    p.[Job Task No_] AS [PartidaCodigo],
    COUNT_BIG(*) AS [NumeroLineas],
    SUM(p.[Total Cost (LCY)]) AS [PresupuestoCoste],
    SUM(CASE WHEN p.[Line Type] IN (1, 2) THEN p.[Line Amount (LCY)] ELSE 0 END) AS [PresupuestoVenta],
    SUM(CASE WHEN p.[Planning Date] <> CONVERT(datetime, '17530101', 112)
        THEN p.[Total Cost (LCY)] ELSE 0 END) AS [BaseCosteMedible],
    SUM(CASE WHEN p.[Line Type] IN (1, 2) AND p.[Planning Date] <> CONVERT(datetime, '17530101', 112)
        THEN p.[Line Amount (LCY)] ELSE 0 END) AS [BaseVentaMedible],
    SUM(CASE WHEN p.[Planning Date] = CONVERT(datetime, '17530101', 112) THEN 1 ELSE 0 END) AS [LineasSinFecha]
FROM [dbo].[CONSTRUCTORA DEMO$Job Planning Line] AS p
GROUP BY p.[Job No_], p.[Job Task No_];
GO
