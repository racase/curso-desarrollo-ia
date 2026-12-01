## Context

El issue 01 pide control económico por obra y partida. La exploración SQL encontró dos empresas, 10 obras en la principal, 120 filas de tareas, 789 líneas de planificación, 2.777 movimientos y 514 mediciones. Al iniciar el cambio no había activos de informe ni vistas de reporting implementadas. Las tablas de dbo se mantienen intactas. La persona acotó después la entrega a Desktop y confirmó su cierre antes del archivo.

La lectura de `tools/generate_seed.py` resuelve las opciones de esta demo: indirectos como `Line Type=0` (Budget), líneas con coste y venta como `2`, consumo `Entry Type=0`, venta/certificación `1`. `expected_md` incluye venta de tipos 1/2 y coste de todos los tipos. Los estados son 0 Planificación, 2 Abierta y 3 Terminada. Las tareas 0 reciben hechos; 3/4 son estructura de inicio y total en el generador. No se generaliza este catálogo a otras instalaciones NAV.

## Goals / Non-Goals

**Goals:** contrato económico reproducible, conservación de obras sin actividad, trazabilidad obra × partida, filtros coherentes, evolución mensual y entrega PBIP validada en Desktop al corte 2026-10-31.

**Non-Goals:** publicación en el servicio, cobros, plazos, hitos, avance planificado, previsión final, RLS, refresco programado, modificación de fixtures o aceptación automática de licencias.

## Decisions

### Fuentes y opciones

Usar solo `[dbo].[CONSTRUCTORA DEMO$…]`; `test_company_rows` identifica expresamente la empresa de pruebas como datos que no deben salir. Conservar todas las obras y tareas con `[Job Task Type]=0`; no incorporar importes de cabeceras ni sumar sus totales además de las partidas.

| Indicador o atributo | Tabla y campo | Regla |
|---|---|---|
| Obra | Job: No_, Description, Status | Estados 0/2/3 con etiquetas anteriores; otro código se muestra como desconocido y requiere aclaración |
| Partida | Job Task: Job No_, Job Task No_, Description | Clave compuesta obra × partida |
| Presupuesto coste BC | Job Planning Line: Total Cost (LCY) | Todos los tipos; incluye indirectos y revisión sin fecha |
| Presupuesto venta BV | Job Planning Line: Line Amount (LCY), Line Type | Tipos 1/2, incluye revisión sin fecha |
| Base de venta medible BVM | Mismos campos y Planning Date | Tipos 1/2 con fecha distinta de 1753-01-01; incluir planificación futura |
| Coste real CR | Job Ledger Entry: Total Cost (LCY), Entry Type, Posting Date | Tipo 0 hasta el corte |
| Certificado C | Job Ledger Entry: Line Amount (LCY), Entry Type, Posting Date | Menos la suma del tipo 1 hasta el corte; nunca ABS |
| Avance A | Job Progress Entry: Completion _, Measurement Date, Entry No_ | Última medición hasta el corte dividida por 100; ausencia = 0 |
| Delegación y tipo | Job: Global Dimension 1 Code / 2 Code | Dimension Value: Dimension Code DELEGACION / TIPOOBRA más Code |
| Jefe | Job: Person Responsible | Resource: No_, Name |

Alternativa descartada: filtrar todo el presupuesto por fecha de corte. El presupuesto total debe incluir el futuro y no confundirse con lo planificado a una fecha, que pertenece al issue 02.

### Fórmulas y reglas económicas

Para cada partida, producción P = redondear(BVM × A, 2), pendiente = P − C, margen previsto = BV − BC, margen real = C − CR. Porcentajes: margen previsto/BV y margen real/C. Se adopta el margen sobre certificado para coincidir con `expected_md`; producción menos coste sería un indicador distinto, no incluido en este cambio.

La revisión sin fecha de OB-25004 (28.000 € de coste y 35.000 € de venta) entra en presupuestos, pero no en BVM ni en el coste presupuestado medible BCM. Así no se declara ejecutada una revisión pendiente de fecha por el hecho de que su partida tenga avance 100 %. Esta decisión reproduce la exclusión de producción del control; no presume que toda línea sin fecha de cualquier ERP tenga esta semántica.

Coste esperado CE = redondear(BCM × A, 2), con BCM igual al presupuesto coste con fecha válida. Para partidas sin venta medible y sin medición propia, como indirectos 10, usar como A el avance físico de la obra ponderado por BVM: suma(BVM × A de partidas con BVM>0) / suma(BVM). No usar producción ya redondeada para ponderar. Es una decisión de esta propuesta, no una regla hallada en NAV. Si no hay base medible, A=0. Si existe medición propia, prevalece. Alternativas: imputar indirectos por tiempo supondría una curva temporal ajena al avance medido; usar cero siempre los presentaría como sobrecoste íntegro.

Desviación D = CR − CE; D%=D/CE. D>0 se destaca como sobrecoste, incluido el caso de coste sin base esperada. Si el denominador de un porcentaje es cero, devolver BLANK y mostrar «—», conservando el importe; no inventar 0 % ni infinito. Pendiente y márgenes conservan su signo.

Usar aritmética decimal; redondeo comercial a céntimos en P y CE por partida y fecha, seguido de suma. Los importes contables se suman sin redondeo intermedio adicional. Los porcentajes agregados se calculan sobre sumas de importes, no promediando porcentajes. Avances fuera de 0..100 son incidencias, no se corrigen silenciosamente.

### Vistas, modelo y tiempo

Proponer una vista por fichero: `01_dim_obra.sql`, `02_dim_partida.sql`, `03_presupuesto_partida.sql`, `04_movimientos_obra.sql` y `05_mediciones_partida.sql`, todas en rpt. La dimensión de partida transportará la clave compuesta y los atributos de obra necesarios para una dimensión obra × partida conformada. El modelo usará esa dimensión para filtrar los hechos con relaciones 1:N de una dirección; sin relaciones entre hechos ni caminos de filtro duplicados. La dimensión de obra SQL sirve para construirla y validar cobertura, no debe introducir otro camino activo en paralelo.

Presupuesto agregado por partida, movimientos al grano de entrada y mediciones al grano de registro. No cruzar directamente tablas de hechos. Mantener el presupuesto sin relación activa con el calendario de movimientos para impedir que el mes recorte la base total.

Crear calendario hasta el corte con mes ordenable. Para cierre mensual, buscar la medición más reciente de cada partida en toda su historia anterior al cierre, conservando el avance cuando no haya medición nueva. Producción del mes = P al cierre − P al cierre anterior; al principio del histórico el saldo anterior es cero. Coste y certificado mensuales usan Posting Date. El corte nunca excede 2026-10-31; la primera versión no reconstruye estados ni versiones históricas de presupuesto, porque las tablas no los guardan.

### Informe y entrega

Resumen con totales y tabla por obra, detalle por obra × partida y evolución mensual en una de esas dos páginas. Mostrar corte, definiciones breves, euros y formato español. Resaltar margen real negativo y desviación positiva; ordenar pendiente numéricamente. Filtros de delegación, tipo, jefe y estado deben propagarse a todos los hechos.

Guardar activos versionables en `powerbi/` mediante PBIP. Administrar tablas, relaciones y medidas del modelo mediante MCP de Power BI. El MCP de modelado no diseña visuales: las páginas se prepararon en PBIR y se comprobaron con la CLI oficial de autoría de informes y capturas reales de Desktop. El proyecto abre con datos cargados; las evidencias están en `docs/validacion/control-economico-obra/`. No guardar secretos en ningún activo. La publicación y el workspace quedan fuera del cierre acordado.

Para mantener el cálculo decimal tras reabrir el PBIP, los importes usan Currency.Type en Power Query y decimal en el modelo. El avance ausente devuelve cero; tres medidas de presentación muestran «—» para porcentajes numéricos BLANK sin alterar las medidas numéricas. El modelo final tiene seis tablas, cinco relaciones y 32 medidas.

### Reconciliación

Controles SQL independientes, ejecutados mediante db/query.sh como reporting, al corte y por obra/partida. Totales observados: BC=30.103.000,00 €, BV=33.735.000,00 €, CR=25.054.416,01 €, C=25.365.250,43 €; margen real derivado=310.834,42 €. Verificar de nuevo durante implementación; no son valores codificados en medidas.

`docs/formador/VALORES_ESPERADOS.md` no está disponible. Si se aporta, comparar sus valores y explicar diferencias. El generador usa cuatro decimales en fracción de avance y guarda dos decimales porcentuales, precisiones equivalentes. Se ejecutó build_rows y se reconstruyó producción con Decimal en memoria, sin invocar main ni escribir archivos: las 10 obras coincidieron al céntimo con el control interno. Este contraste no sustituye la reconciliación SQL/modelo. No aceptar tolerancias que oculten descuadres ni modificar fixtures. Para OB-25004, producción excluye la revisión, mientras BV la incluye.

## Risks / Trade-offs

- [Margen sobre certificado sensible al ritmo de facturación] → Etiquetar definición en el informe y mostrar producción y pendiente al lado.
- [Indirectos sin medición] → Imputación por avance ponderado explícita y verificable; no presentarla como dato NAV.
- [Estado/presupuesto actuales en meses históricos] → Informar que la evolución usa presupuesto actual y filtros de estado actuales.
- [Redondeo inconsistente entre SQL y DAX] → Misma regla decimal por partida y reconciliación exacta con SQL y control del generador.
- [Códigos nuevos o referencias huérfanas] → Validación previa; no adivinar etiquetas ni omitir importes silenciosamente.
- [Diferencias entre la sesión abierta y el PBIP guardado] → Reabrir el proyecto, cargar datos, repetir el cuadre y capturar las dos páginas. La validación final de 2.200 filas de partida/mes y 28.600 comparaciones pasó con diferencia monetaria cero.
- [Esquemas PBIR actualizados por Desktop aún no descargables] → Registrar los dos avisos del validador y mantener la versión nativa guardada por Desktop; comprobar la apertura y el renderizado reales sin rebajar los esquemas.

## Migration Plan

1. Verificar conexión, opciones y controles; aplicar vistas rpt con reporting mediante db/query.sh, sin tocar dbo.
2. Construir modelo mediante MCP y reconciliar antes de diseñar el informe.
3. Crear visuales, comprobar filtros y guardar activos; abrir el PBIP en Desktop, recargar datos, repetir la reconciliación y revisar capturas de ambas páginas.
4. Si hay fallo, conservar el informe anterior si existe y restaurar la versión previa de los activos/vistas afectadas; no reiniciar ni borrar el volumen de NAVDEMO.

## Open Questions

No quedan decisiones pendientes para el cierre Desktop confirmado por la persona. La ausencia del documento de control del formador consta en la evidencia; se contrastó el generador en memoria. Una publicación futura en el servicio queda fuera de este cambio y requerirá definir workspace, acceso y validación publicados.
