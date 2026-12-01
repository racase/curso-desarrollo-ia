## 1. Controles de origen

- [x] 1.1 Verificar NAVDEMO saludable y ejecutar controles mediante db/query.sh como reporting, al corte 2026-10-31, sin modificar dbo ni fixtures.
- [x] 1.2 Registrar controles SQL por obra y partida: presupuestos, coste, certificado, última medición y producción; comprobar claves, referencias, opciones observadas, avances válidos y revisión sin fecha de OB-25004.
- [x] 1.3 Contrastar controles con expected_md del generador sin invocar su escritura; comparar VALORES_ESPERADOS.md si está disponible y documentar su ausencia si no lo está. Exigir diferencia cero para definiciones equivalentes.

## 2. Vistas de reporting

- [x] 2.1 Crear sql/rpt/01_dim_obra.sql con códigos y nombres de delegación, tipo, jefe y estado, preservando las 10 obras de la empresa principal.
- [x] 2.2 Crear sql/rpt/02_dim_partida.sql con tareas tipo 0, clave compuesta y atributos de obra, sin filas de cabecera ni total.
- [x] 2.3 Crear sql/rpt/03_presupuesto_partida.sql con coste y venta completos y bases medibles separadas, incluyendo indirectos y tratando la fecha NAV vacía.
- [x] 2.4 Crear sql/rpt/04_movimientos_obra.sql con fecha, partida, coste de consumo y certificado con signo normalizado, conservando abonos.
- [x] 2.5 Crear sql/rpt/05_mediciones_partida.sql con fecha, Entry No_ y avance acumulado, preservando el histórico para cierres mensuales.
- [x] 2.6 Aplicar cada fichero mediante db/query.sh -f como reporting y reconciliar cardinalidades e importes contra los controles de origen, sin cruzar hechos entre sí.

## 3. Modelo semántico y medidas

- [x] 3.1 Conectar la sesión de Power BI mediante MCP; si aparece licencia, esperar su aceptación por la persona. Conectar a 127.0.0.1,14330/NAVDEMO sin persistir credenciales en archivos.
- [x] 3.2 Crear mediante MCP la dimensión conformada obra × partida, hechos de presupuesto, movimientos y mediciones y calendario; establecer relaciones 1:N de una dirección sin caminos ambiguos ni filtro temporal sobre presupuesto total.
- [x] 3.3 Implementar mediante MCP presupuestos, coste, certificado, último avance al cierre, producción y pendiente, con arrastre de medición y redondeo decimal por partida.
- [x] 3.4 Implementar mediante MCP margen previsto y real sobre certificado, coste esperado, imputación de indirectos por avance ponderado y desviación; porcentajes sobre sumas y BLANK cuando el denominador sea cero.
- [x] 3.5 Implementar evolución mensual: coste y certificado por Posting Date, producción por diferencias de acumulados; excluir fechas posteriores al corte.
- [x] 3.6 Ejecutar consultas DAX y comparar con SQL por obra, partida y mes, incluidas OB-26003, pérdida de OB-25002, revisión de OB-25004 e indirectos; verificar sumas mensuales, ceros, negativos, abonos y meses sin medición nueva.

## 4. Informe y activos

- [x] 4.1 Crear página resumen con indicadores y tabla de obras ordenable por pendiente, filtros comunes y fecha de corte visible.
- [x] 4.2 Crear detalle obra × partida y evolución mensual en una de las dos páginas, con destacados de margen negativo y sobrecoste positivo, incluidos casos sin base esperada.
- [x] 4.3 Aplicar formato español en euros y porcentajes, explicar margen real y pendiente de certificar y comprobar coherencia de los cuatro filtros entre visuales y páginas.
- [x] 4.4 Guardar activos versionables preferentemente PBIP en powerbi/ y evidencia de validación y capturas en docs/validacion/control-economico-obra/, sin secretos. Identificar y registrar cualquier limitación concreta de edición visual sin dar tareas pendientes por completadas.

## 5. Cierre de la entrega Desktop

- [x] 5.1 Revisar los escenarios de la especificación ajustada a Desktop, documentar comandos y resultados y confirmar el cierre con la persona, manteniendo fuera publicación, hitos, avance planificado, previsión final, cobros, RLS y refresco programado.

Las tareas originales 5.1 (workspace) y 5.2 (publicación) se retiraron del alcance por decisión expresa de la persona: «Solo en power bi desktop». No se realizaron ni se cuentan como completadas. La tarea original 5.3 de aceptación se adaptó al cierre local y se renumeró como 5.1. La persona confirmó que todo estaba cerrado antes del archivo.
