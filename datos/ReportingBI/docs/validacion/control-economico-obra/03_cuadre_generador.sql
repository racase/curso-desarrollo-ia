-- Referencia obtenida en memoria de build_rows/expected_md, sin ejecutar main.
-- No regenera fixtures ni modifica dbo. Ejecutar mediante db/query.sh -f.
:r docs/validacion/control-economico-obra/02_cuadre_vistas.sql

CREATE TABLE #EsperadoObra (
    [ObraId] nvarchar(20) COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
    [PresupuestoCoste] decimal(19,2) NOT NULL,
    [PresupuestoVenta] decimal(19,2) NOT NULL,
    [CosteReal] decimal(19,2) NOT NULL,
    [Certificado] decimal(19,2) NOT NULL,
    [Produccion] decimal(19,2) NOT NULL
);
INSERT INTO #EsperadoObra VALUES
(N'OB-25001', 6052000.00, 6800000.00, 6081367.59, 6800000.00, 6800000.00),
(N'OB-25002', 2208000.00, 2400000.00, 2525524.14, 2400000.00, 2400000.00),
(N'OB-25003', 4488000.00, 5100000.00, 4298541.71, 4263100.20, 4540672.80),
(N'OB-25004', 1420000.00, 1635000.00, 1389765.92, 1600000.00, 1600000.00),
(N'OB-25005', 3510000.00, 3900000.00, 2846534.34, 2400076.23, 3151629.00),
(N'OB-25006', 3780000.00, 4200000.00, 3072276.21, 3132486.00, 3351902.40),
(N'OB-25007', 1092000.00, 1200000.00, 1096906.65, 1200000.00, 1200000.00),
(N'OB-26001', 2880000.00, 3200000.00, 2137186.58, 2067296.00, 2371411.20),
(N'OB-26002', 3872000.00, 4400000.00, 1606312.87, 1502292.00, 1801879.20),
(N'OB-26003', 801000.00, 900000.00, 0.00, 0.00, 0.00);

SELECT [ObraId], SUM([PresupuestoCoste]) AS [PresupuestoCoste], SUM([PresupuestoVenta]) AS [PresupuestoVenta],
    SUM([CosteReal]) AS [CosteReal], SUM([Certificado]) AS [Certificado], SUM([Produccion]) AS [Produccion]
INTO #NavObra FROM #NavPartida GROUP BY [ObraId];
IF EXISTS (SELECT * FROM #EsperadoObra EXCEPT SELECT * FROM #NavObra)
OR EXISTS (SELECT * FROM #NavObra EXCEPT SELECT * FROM #EsperadoObra)
    THROW 51200, N'Descuadre respecto a expected_md del generador.', 1;

SELECT SUM([PresupuestoCoste]) AS [PresupuestoCoste], SUM([PresupuestoVenta]) AS [PresupuestoVenta],
    SUM([CosteReal]) AS [CosteReal], SUM([Certificado]) AS [Certificado], SUM([Produccion]) AS [Produccion],
    SUM([Produccion] - [Certificado]) AS [PendienteCertificar], SUM([Certificado] - [CosteReal]) AS [MargenReal]
FROM #NavObra;
PRINT N'OK: las 10 obras coinciden con expected_md del generador, diferencia cero a céntimos.';
