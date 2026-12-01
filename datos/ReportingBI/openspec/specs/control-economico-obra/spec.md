# control-economico-obra Specification

## Purpose

Ofrecer a dirección un control económico de CONSTRUCTORA DEMO por obra y partida en Power BI Desktop, con cálculos trazables a NAVDEMO y reconciliados al corte del 31/10/2026 para detectar pérdidas, sobrecostes y producción pendiente de certificar.

## Requirements

### Requirement: Empresa, grano y cobertura
El sistema SHALL usar exclusivamente CONSTRUCTORA DEMO, preservar sus obras y partidas de registro (Job Task Type=0) y excluir cabeceras, totales y empresa de pruebas. SHALL identificar partidas mediante Job No_ más Job Task No_ y evitar multiplicación de importes al combinar hechos.

#### Scenario: Obra sin actividad
- **WHEN** se consulta OB-26003 al 31/10/2026
- **THEN** aparece con presupuesto de coste 801.000 € y de venta 900.000 €, con coste real, producción y certificado iguales a cero, y porcentajes sin denominador representados como «—».

#### Scenario: Empresa de pruebas
- **WHEN** se consulta el informe sin filtros
- **THEN** contiene las 10 obras de la empresa principal y excluye PRUEBA-01 y sus 3.000 € de coste.

### Requirement: Presupuestos completos y base medible
El sistema SHALL calcular presupuesto de coste sumando Total Cost (LCY) de Job Planning Line de todos los tipos y presupuesto de venta sumando Line Amount (LCY) de tipos 1/2. SHALL incluir planificación futura y la revisión sin fecha en ambos presupuestos. SHALL excluir la fecha NAV 1753-01-01 de las bases de coste y venta medibles usadas para valorar ejecución, conservando el resto de líneas futuras.

#### Scenario: Costes indirectos incluidos
- **WHEN** se consulta el presupuesto total de la empresa principal con los datos explorados
- **THEN** el coste es 30.103.000,00 €, incluidos 2.022.000,00 € de líneas tipo 0, y la venta es 33.735.000,00 €.

#### Scenario: Revisión sin fecha
- **WHEN** se calculan indicadores para OB-25004
- **THEN** la revisión de 28.000 € de coste y 35.000 € de venta se incluye en presupuestos y se excluye de las bases medibles de producción y coste esperado.

### Requirement: Coste real y certificado
El sistema SHALL sumar Total Cost (LCY) de Job Ledger Entry con Entry Type=0 como coste real y el negativo de la suma de Line Amount (LCY) con Entry Type=1 como certificado, usando Posting Date hasta el corte inclusive. SHALL conservar el efecto de abonos y ajustes sin aplicar valor absoluto.

#### Scenario: Control contable global
- **WHEN** se consultan los datos explorados al 31/10/2026
- **THEN** coste real es 25.054.416,01 € y certificado es 25.365.250,43 €.

#### Scenario: Ajuste de certificación
- **WHEN** una partida tiene movimientos tipo 1 de −1.000 € y +200 €
- **THEN** el certificado neto es 800 €.

### Requirement: Producción acumulada y pendiente de certificar
El sistema SHALL obtener por partida la última medición con Measurement Date hasta el cierre, usando Entry No_ mayor para desempate, y dividir Completion _ entre 100. SHALL usar cero si no existe medición y señalar valores fuera de 0..100 como incidencia. SHALL calcular producción como base de venta medible por avance, redondeada comercialmente a céntimos por partida. SHALL calcular pendiente como producción menos certificado, conservar negativos y no presentarlo como saldo pendiente de cobro.

#### Scenario: Último avance acumulado
- **WHEN** una partida con base medible de 10.000 € tiene mediciones de 20 % y 50 % antes del cierre
- **THEN** su producción es 5.000 €, sin sumar porcentajes ni mediciones.

#### Scenario: Certificación por delante de producción
- **WHEN** producción es 5.000 € y certificado es 6.000 €
- **THEN** pendiente de certificar es −1.000 €.

### Requirement: Márgenes y porcentajes agregados
El sistema SHALL calcular margen previsto como presupuesto de venta menos presupuesto de coste y margen real como certificado menos coste real. SHALL calcular sus porcentajes dividiendo por presupuesto de venta y certificado, respectivamente. SHALL agregar importes antes de calcular porcentajes y devolver BLANK, mostrado como «—», cuando el denominador sea cero.

#### Scenario: Obra terminada con pérdidas
- **WHEN** se consulta OB-25002 al corte explorado
- **THEN** con certificado 2.400.000,00 € y coste 2.525.524,14 €, el margen real es −125.524,14 € y se destaca como negativo.

#### Scenario: Total ponderado
- **WHEN** se agrupan partidas con distintos presupuestos y márgenes
- **THEN** el porcentaje previsto es la suma de márgenes dividida por la suma de presupuestos de venta, sin promediar porcentajes individuales.

### Requirement: Coste esperado y desviación
El sistema SHALL calcular coste esperado como base de coste medible por avance de la partida, redondeado comercialmente a céntimos. Para partidas sin venta medible ni medición propia, SHALL usar avance de la obra ponderado por las bases de venta medibles positivas de sus partidas; si no hay base, el avance SHALL ser cero. Una medición propia SHALL prevalecer. SHALL calcular desviación como coste real menos coste esperado y porcentaje como desviación/coste esperado, con BLANK si este es cero. SHALL destacar toda desviación positiva, incluido coste sin base esperada.

#### Scenario: Sobrecoste para ejecución parcial
- **WHEN** una partida tiene base de coste 1.000 €, avance 50 % y coste real 600 €
- **THEN** coste esperado es 500 €, desviación es 100 € y 20 %, y se destaca.

#### Scenario: Indirectos sin medición
- **WHEN** la partida de indirectos tiene base de coste 100 € y la obra tiene bases de venta 1.000 € al 50 % y 3.000 € al 100 %
- **THEN** el avance imputado es 87,5 % y el coste esperado de indirectos es 87,50 €.

#### Scenario: Coste sin ejecución esperada
- **WHEN** existe coste real positivo con coste esperado cero
- **THEN** se destaca la desviación en euros y el porcentaje se muestra como «—», sin error ni infinito.

### Requirement: Evolución mensual y fecha de corte
El sistema SHALL mostrar coste y certificado por mes de Posting Date y producción mensual como diferencia entre producción acumulada al cierre de mes y al cierre anterior. SHALL arrastrar la última medición aunque no se registre una nueva en ese mes. SHALL mostrar corte 31/10/2026 y excluir movimientos y mediciones posteriores. Los presupuestos y atributos de obra SHALL representar la versión actual disponible, sin afirmar reconstrucción histórica de sus versiones.

#### Scenario: Mes sin medición nueva
- **WHEN** una partida registra 50 % en enero y su siguiente medición es en marzo
- **THEN** febrero conserva 50 % de avance acumulado y su producción mensual es cero.

#### Scenario: Suma del histórico mensual
- **WHEN** se suman los meses desde el inicio de los datos hasta el corte
- **THEN** las sumas de coste, certificado y producción mensual coinciden al céntimo con sus acumulados al corte.

### Requirement: Resumen, detalle y filtros coherentes
El informe SHALL incluir página resumen con indicadores y tabla por obra, página de detalle obra × partida y evolución mensual en una de ellas. SHALL permitir filtros por delegación, tipo, jefe y estado que afecten a todos los visuales; ordenar pendiente numéricamente; destacar márgenes reales negativos y desviaciones positivas; y usar euros y formato español. SHALL mostrar las definiciones de margen real y pendiente de certificar.

#### Scenario: Filtro de obra y detalle
- **WHEN** se filtra una delegación y una obra en el resumen y se consulta su detalle
- **THEN** presupuesto y hechos corresponden al mismo conjunto y los importes del detalle suman los del resumen.

#### Scenario: Orden de pendiente
- **WHEN** se ordena de mayor a menor la columna de pendiente de certificar
- **THEN** las obras se ordenan por importe numérico en euros, conservando los negativos.

### Requirement: Reconciliación y entrega Desktop verificable
La entrega SHALL incluir activos de informe versionables y evidencia de reconciliación por obra, partida y mes frente a consultas SQL independientes de los datos persistidos, con diferencia cero a céntimos para las fórmulas definidas. SHALL contrastar el control interno del generador con las mismas definiciones y documentar cualquier diferencia investigada, sin aceptarla como tolerancia; el documento del formador SHALL compararse si está disponible y su ausencia SHALL constar. El modelo SHALL modificarse mediante el MCP de Power BI y la licencia SHALL aceptarla la persona. La entrega SHALL incluir un proyecto PBIP que abra en Power BI Desktop, con sus datos cargados y las dos páginas verificadas visualmente. La publicación en el servicio SHALL quedar fuera de este alcance.

#### Scenario: Reconciliación de producción
- **WHEN** se compara la producción por obra del informe con SQL y el control del generador usando las bases medibles definidas
- **THEN** la diferencia es cero a céntimos y cualquier descuadre se investiga antes de aceptar la entrega.

#### Scenario: Entrega local comprobada
- **WHEN** se declara completada la entrega en Desktop
- **THEN** se aporta la ruta del proyecto PBIP, capturas de Resumen y Detalle de obra y evidencia de que los visuales, filtros y totales funcionan con datos cargados, sin exigir publicación en el servicio.
