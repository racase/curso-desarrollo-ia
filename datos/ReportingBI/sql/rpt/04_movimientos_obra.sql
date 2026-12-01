-- Histórico hasta el corte de la demo inclusive. Importes conservan precisión NAV.
-- Entry Type 0: consumo; 1: venta. Invertir signo, nunca aplicar ABS.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER VIEW [rpt].[movimientos_obra]
AS
SELECT
    m.[Entry No_] AS [MovimientoId],
    CONCAT(LEN(m.[Job No_]), N':', m.[Job No_], m.[Job Task No_]) AS [PartidaId],
    m.[Job No_] AS [ObraId],
    m.[Job Task No_] AS [PartidaCodigo],
    CONVERT(date, NULLIF(m.[Posting Date], CONVERT(datetime, '17530101', 112))) AS [FechaRegistro],
    m.[Document No_] AS [DocumentoId],
    m.[Description] AS [Descripcion],
    m.[Entry Type] AS [TipoMovimientoCodigo],
    m.[Type] AS [TipoRecursoCodigo],
    m.[No_] AS [RecursoCodigo],
    CASE WHEN m.[Entry Type] = 0 THEN m.[Total Cost (LCY)] ELSE 0 END AS [CosteReal],
    CASE WHEN m.[Entry Type] = 1 THEN -m.[Line Amount (LCY)] ELSE 0 END AS [Certificado]
FROM [dbo].[CONSTRUCTORA DEMO$Job Ledger Entry] AS m
WHERE m.[Posting Date] < CONVERT(datetime, '20261101', 112);
GO
