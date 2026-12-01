## Why

Dirección necesita detectar obras y partidas con pérdidas, sobrecostes y producción pendiente de certificar sin consolidar exportaciones manuales con criterios distintos. El issue 01 requiere un informe único, trazable a NAVDEMO y reconciliado al corte del 31/10/2026.

## What Changes

- Incorporar exclusivamente CONSTRUCTORA DEMO, con todas sus obras y partidas de registro, excluyendo la empresa de pruebas y las filas de cabecera y total.
- Definir presupuesto de coste y venta, coste real, producción medida, certificado, pendiente de certificar, márgenes y desviación de coste, incluidos signos, indirectos, fechas vacías y divisiones por cero.
- Basar el mapeo de opciones en el generador de esta demo: coste presupuestado de todos los tipos de línea, venta de tipos 1/2, consumo de tipo de movimiento 0 y certificado de tipo 1 con signo invertido.
- Adoptar margen real como certificado menos coste, conforme al control del generador; diferenciarlo de producción menos coste. Pendiente de certificar no representa cobros pendientes.
- Preparar vistas de reporting y un modelo semántico que eviten multiplicar importes al cruzar hechos.
- Incorporar resumen, detalle obra × partida, evolución mensual y filtros coherentes por delegación, tipo, jefe y estado; publicar en el área de trabajo de la demo.
- Reconciliar cada obra y partida contra SQL y contrastar el control del generador con las mismas reglas de redondeo.
- Mantener fuera de alcance plazos, hitos, avance planificado, previsión a fin de obra, cobros, RLS y refresco programado.

## Capabilities

### New Capabilities

- `control-economico-obra`: contrato de fuentes y cálculos económicos, informe Power BI, reconciliación y publicación.

### Modified Capabilities

Ninguna: no existen especificaciones principales previas.

## Impact

- Futuras vistas en `sql/rpt/`, una por fichero, consultadas y aplicadas mediante `db/query.sh` como reporting; sin alterar dbo ni regenerar fixtures.
- Nuevo modelo semántico administrado mediante el MCP de Power BI y activos de informe versionables en el repositorio.
- Dependencia de Power BI Desktop/servicio y de acceso al área de trabajo de la demo. La aceptación de licencia corresponde a la persona.
- La definición de control está en `tools/generate_seed.py`; `docs/formador/VALORES_ESPERADOS.md` no está presente en el checkout explorado. El contraste en memoria de producción coincide para las 10 obras; queda la reconciliación SQL/modelo en implementación, sin generar datos nuevos en esta fase.
