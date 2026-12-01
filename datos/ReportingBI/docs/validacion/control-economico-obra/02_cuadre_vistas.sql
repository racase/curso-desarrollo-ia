-- Ejecutar desde /project con db/query.sh -f; no crea objetos persistentes.
:r docs/validacion/control-economico-obra/01_origen.sql

-- Una fila por clave; evita que EXCEPT oculte duplicados.
IF EXISTS (SELECT [ObraId] FROM [rpt].[dim_obra] GROUP BY [ObraId] HAVING COUNT(*) > 1)
OR EXISTS (SELECT [PartidaId] FROM [rpt].[dim_partida] GROUP BY [PartidaId] HAVING COUNT(*) > 1)
OR EXISTS (SELECT [PartidaId] FROM [rpt].[presupuesto_partida] GROUP BY [PartidaId] HAVING COUNT(*) > 1)
OR EXISTS (SELECT [MovimientoId] FROM [rpt].[movimientos_obra] GROUP BY [MovimientoId] HAVING COUNT(*) > 1)
OR EXISTS (SELECT [MedicionId] FROM [rpt].[mediciones_partida] GROUP BY [MedicionId] HAVING COUNT(*) > 1)
    THROW 51100, N'Clave duplicada en una vista.', 1;

IF (SELECT COUNT(*) FROM [rpt].[dim_obra]) <> (SELECT COUNT(*) FROM [dbo].[CONSTRUCTORA DEMO$Job])
OR (SELECT COUNT(*) FROM [rpt].[dim_partida]) <> (SELECT COUNT(*) FROM [dbo].[CONSTRUCTORA DEMO$Job Task] WHERE [Job Task Type] = 0)
OR (SELECT COUNT(*) FROM [rpt].[movimientos_obra]) <> (SELECT COUNT(*) FROM [dbo].[CONSTRUCTORA DEMO$Job Ledger Entry] WHERE [Posting Date] < CONVERT(datetime, '20261101', 112))
OR (SELECT COUNT(*) FROM [rpt].[mediciones_partida]) <> (SELECT COUNT(*) FROM [dbo].[CONSTRUCTORA DEMO$Job Progress Entry] WHERE [Measurement Date] < CONVERT(datetime, '20261101', 112))
    THROW 51101, N'Cardinalidad diferente a NAV.', 1;

-- Dimensiones: referencias, nombres y clave compuesta, sin depender de los hechos.
IF EXISTS (
    SELECT 1 FROM [rpt].[dim_obra] AS v
    LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Job] AS j ON j.[No_] = v.[ObraId]
    LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Customer] AS c ON c.[No_] = j.[Bill-to Customer No_]
    LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Dimension Value] AS d ON d.[Dimension Code] = N'DELEGACION' AND d.[Code] = j.[Global Dimension 1 Code]
    LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Dimension Value] AS t ON t.[Dimension Code] = N'TIPOOBRA' AND t.[Code] = j.[Global Dimension 2 Code]
    LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Resource] AS r ON r.[No_] = j.[Person Responsible]
    WHERE j.[No_] IS NULL OR EXISTS (
        SELECT v.[ObraNombre], v.[ClienteId], v.[ClienteNombre], v.[EstadoCodigo], v.[EstadoNombre],
            v.[DelegacionCodigo], v.[DelegacionNombre], v.[TipoObraCodigo], v.[TipoObraNombre], v.[JefeObraId], v.[JefeObraNombre],
            v.[FechaCreacion], v.[FechaInicio], v.[FechaFinPlanificada]
        EXCEPT
        SELECT j.[Description], j.[Bill-to Customer No_], c.[Name], j.[Status],
            CASE j.[Status] WHEN 0 THEN N'Planificación' WHEN 2 THEN N'Abierta' WHEN 3 THEN N'Terminada' ELSE N'Desconocido' END,
            j.[Global Dimension 1 Code], d.[Name], j.[Global Dimension 2 Code], t.[Name], j.[Person Responsible], r.[Name],
            CONVERT(date, NULLIF(j.[Creation Date], CONVERT(datetime, '17530101', 112))),
            CONVERT(date, NULLIF(j.[Starting Date], CONVERT(datetime, '17530101', 112))),
            CONVERT(date, NULLIF(j.[Ending Date], CONVERT(datetime, '17530101', 112)))
    )
) THROW 51102, N'Dimensión obra diferente a NAV.', 1;

IF EXISTS (
    SELECT 1 FROM [rpt].[dim_partida] AS v
    LEFT JOIN [dbo].[CONSTRUCTORA DEMO$Job Task] AS t ON t.[Job No_] = v.[ObraId] AND t.[Job Task No_] = v.[PartidaCodigo]
    LEFT JOIN [rpt].[dim_obra] AS o ON o.[ObraId] = v.[ObraId]
    WHERE t.[Job Task Type] IS NULL OR t.[Job Task Type] <> 0 OR o.[ObraId] IS NULL
      OR v.[PartidaNombre] <> t.[Description]
      OR v.[PartidaId] <> CONCAT(LEN(t.[Job No_]), N':', t.[Job No_], t.[Job Task No_])
      OR EXISTS (
          SELECT v.[ObraNombre], v.[ClienteId], v.[ClienteNombre], v.[EstadoCodigo], v.[EstadoNombre], v.[DelegacionCodigo], v.[DelegacionNombre], v.[TipoObraCodigo], v.[TipoObraNombre], v.[JefeObraId], v.[JefeObraNombre]
          EXCEPT
          SELECT o.[ObraNombre], o.[ClienteId], o.[ClienteNombre], o.[EstadoCodigo], o.[EstadoNombre], o.[DelegacionCodigo], o.[DelegacionNombre], o.[TipoObraCodigo], o.[TipoObraNombre], o.[JefeObraId], o.[JefeObraNombre]
      )
) THROW 51103, N'Dimensión partida diferente a NAV.', 1;

-- Comprobación fila a fila, con precisión original de los importes.
SELECT m.[Entry No_] AS [MovimientoId], CONCAT(LEN(m.[Job No_]), N':', m.[Job No_], m.[Job Task No_]) AS [PartidaId],
    m.[Job No_] AS [ObraId], m.[Job Task No_] AS [PartidaCodigo],
    CONVERT(date, NULLIF(m.[Posting Date], CONVERT(datetime, '17530101', 112))) AS [FechaRegistro],
    m.[Document No_] AS [DocumentoId], m.[Description] AS [Descripcion], m.[Entry Type] AS [TipoMovimientoCodigo],
    m.[Type] AS [TipoRecursoCodigo], m.[No_] AS [RecursoCodigo],
    CASE WHEN m.[Entry Type] = 0 THEN m.[Total Cost (LCY)] ELSE 0 END AS [CosteReal],
    CASE WHEN m.[Entry Type] = 1 THEN -m.[Line Amount (LCY)] ELSE 0 END AS [Certificado]
INTO #NavMovimientos
FROM [dbo].[CONSTRUCTORA DEMO$Job Ledger Entry] AS m
WHERE m.[Posting Date] < CONVERT(datetime, '20261101', 112);

IF EXISTS (SELECT * FROM #NavMovimientos EXCEPT SELECT * FROM [rpt].[movimientos_obra])
OR EXISTS (SELECT * FROM [rpt].[movimientos_obra] EXCEPT SELECT * FROM #NavMovimientos)
    THROW 51104, N'Movimientos diferentes a NAV.', 1;

SELECT g.[Entry No_] AS [MedicionId], CONCAT(LEN(g.[Job No_]), N':', g.[Job No_], g.[Job Task No_]) AS [PartidaId],
    g.[Job No_] AS [ObraId], g.[Job Task No_] AS [PartidaCodigo],
    CONVERT(date, NULLIF(g.[Measurement Date], CONVERT(datetime, '17530101', 112))) AS [FechaMedicion],
    g.[Completion _] AS [AvancePorcentaje],
    CAST(g.[Completion _] / CAST(100 AS decimal(3,0)) AS decimal(28,20)) AS [AvanceFraccion],
    g.[Measured By] AS [MedidoPorId], CAST(CASE WHEN g.[Completion _] BETWEEN 0 AND 100 THEN 1 ELSE 0 END AS bit) AS [AvanceValido]
INTO #NavMediciones
FROM [dbo].[CONSTRUCTORA DEMO$Job Progress Entry] AS g
WHERE g.[Measurement Date] < CONVERT(datetime, '20261101', 112);

IF EXISTS (SELECT * FROM #NavMediciones EXCEPT SELECT * FROM [rpt].[mediciones_partida])
OR EXISTS (SELECT * FROM [rpt].[mediciones_partida] EXCEPT SELECT * FROM #NavMediciones)
    THROW 51105, N'Mediciones diferentes a NAV.', 1;

SELECT CONCAT(LEN([Job No_]), N':', [Job No_], [Job Task No_]) AS [PartidaId],
    [Job No_] AS [ObraId], [Job Task No_] AS [PartidaCodigo], COUNT_BIG(*) AS [NumeroLineas],
    SUM([Total Cost (LCY)]) AS [PresupuestoCoste],
    SUM(CASE WHEN [Line Type] IN (1, 2) THEN [Line Amount (LCY)] ELSE 0 END) AS [PresupuestoVenta],
    SUM(CASE WHEN [Planning Date] <> CONVERT(datetime, '17530101', 112) THEN [Total Cost (LCY)] ELSE 0 END) AS [BaseCosteMedible],
    SUM(CASE WHEN [Line Type] IN (1, 2) AND [Planning Date] <> CONVERT(datetime, '17530101', 112) THEN [Line Amount (LCY)] ELSE 0 END) AS [BaseVentaMedible],
    SUM(CASE WHEN [Planning Date] = CONVERT(datetime, '17530101', 112) THEN 1 ELSE 0 END) AS [LineasSinFecha]
INTO #NavPresupuesto
FROM [dbo].[CONSTRUCTORA DEMO$Job Planning Line]
GROUP BY [Job No_], [Job Task No_];

IF EXISTS (SELECT * FROM #NavPresupuesto EXCEPT SELECT * FROM [rpt].[presupuesto_partida])
OR EXISTS (SELECT * FROM [rpt].[presupuesto_partida] EXCEPT SELECT * FROM #NavPresupuesto)
    THROW 51106, N'Presupuesto diferente a NAV.', 1;

-- Reconstrucción económica usando solo vistas. Sin producto cartesiano de hechos.
WITH [Movimientos] AS (
    SELECT [PartidaId], SUM([CosteReal]) AS [CosteReal], SUM([Certificado]) AS [Certificado]
    FROM [rpt].[movimientos_obra] GROUP BY [PartidaId]
), [Mediciones] AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY [PartidaId] ORDER BY [FechaMedicion] DESC, [MedicionId] DESC) AS [Orden]
    FROM [rpt].[mediciones_partida]
)
SELECT d.[ObraId], d.[PartidaCodigo],
    CAST(COALESCE(p.[PresupuestoCoste], 0) AS decimal(19,2)) AS [PresupuestoCoste],
    CAST(COALESCE(p.[PresupuestoVenta], 0) AS decimal(19,2)) AS [PresupuestoVenta],
    CAST(COALESCE(p.[BaseCosteMedible], 0) AS decimal(19,2)) AS [BaseCosteMedible],
    CAST(COALESCE(p.[BaseVentaMedible], 0) AS decimal(19,2)) AS [BaseVentaMedible],
    CAST(COALESCE(m.[CosteReal], 0) AS decimal(19,2)) AS [CosteReal],
    CAST(COALESCE(m.[Certificado], 0) AS decimal(19,2)) AS [Certificado],
    g.[MedicionId] AS [UltimaMedicionId], g.[FechaMedicion],
    CAST(COALESCE(g.[AvancePorcentaje], 0) AS decimal(9,4)) AS [AvancePorcentaje],
    CAST(ROUND(CAST(COALESCE(p.[BaseVentaMedible], 0) AS decimal(19,2))
        * CAST(COALESCE(g.[AvancePorcentaje], 0) AS decimal(9,4)) / 100, 2) AS decimal(19,2)) AS [Produccion]
INTO #RptPartida
FROM [rpt].[dim_partida] AS d
LEFT JOIN [rpt].[presupuesto_partida] AS p ON p.[PartidaId] = d.[PartidaId]
LEFT JOIN [Movimientos] AS m ON m.[PartidaId] = d.[PartidaId]
LEFT JOIN [Mediciones] AS g ON g.[PartidaId] = d.[PartidaId] AND g.[Orden] = 1;

IF EXISTS (SELECT * FROM #NavPartida EXCEPT SELECT * FROM #RptPartida)
OR EXISTS (SELECT * FROM #RptPartida EXCEPT SELECT * FROM #NavPartida)
    THROW 51107, N'Descuadre económico por partida.', 1;

SELECT r.[ObraId], COUNT(*) AS [Partidas],
    SUM(r.[PresupuestoCoste] - n.[PresupuestoCoste]) AS [DiferenciaPresupuestoCoste],
    SUM(r.[PresupuestoVenta] - n.[PresupuestoVenta]) AS [DiferenciaPresupuestoVenta],
    SUM(r.[CosteReal] - n.[CosteReal]) AS [DiferenciaCosteReal],
    SUM(r.[Certificado] - n.[Certificado]) AS [DiferenciaCertificado],
    SUM(r.[Produccion] - n.[Produccion]) AS [DiferenciaProduccion]
FROM #RptPartida AS r JOIN #NavPartida AS n ON n.[ObraId] = r.[ObraId] AND n.[PartidaCodigo] = r.[PartidaCodigo]
GROUP BY r.[ObraId] ORDER BY r.[ObraId];

SELECT N'dim_obra' AS [Vista], COUNT_BIG(*) AS [Filas] FROM [rpt].[dim_obra]
UNION ALL SELECT N'dim_partida', COUNT_BIG(*) FROM [rpt].[dim_partida]
UNION ALL SELECT N'presupuesto_partida', COUNT_BIG(*) FROM [rpt].[presupuesto_partida]
UNION ALL SELECT N'movimientos_obra', COUNT_BIG(*) FROM [rpt].[movimientos_obra]
UNION ALL SELECT N'mediciones_partida', COUNT_BIG(*) FROM [rpt].[mediciones_partida];
PRINT N'OK: dimensiones, claves, presupuesto, movimientos, mediciones y economía por partida/obra cuadran con NAV.';
