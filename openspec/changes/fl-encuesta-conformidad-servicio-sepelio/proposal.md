## Why

El cliente necesita medir la conformidad del servicio de sepelio prestado (primer contacto,
información brindada, trato del personal, limpieza, inconvenientes) mediante una encuesta de
respuestas cerradas. El sistema de checklists dinámicos de `formulario_servicio_sepelios` /
`generador_automatico_formularios` ya soporta exactamente este tipo de preguntas (`TIPO='Menu'`,
`'Lógico'`, `'Memo'`), pero hoy no existe ninguna plantilla de encuesta de conformidad ni un
catálogo reutilizable de escalas de respuesta cerrada (el único `TIPO='Menu'` configurado en todo
el sistema es un ejemplo de prueba, 0 preguntas reales lo usan).

## What Changes

- Nuevo catálogo reutilizable de escalas de respuesta cerrada: tablas `ESCALAS_RESPUESTA_CERRADA`
  y `ESCALAS_RESPUESTA_CERRADA_OPC`, con 2 escalas cargadas (satisfacción 5 niveles
  Excelente/Muy buena/Buena/Regular/Mala, y Sí/Parcialmente/No).
- Nueva plantilla de formulario `CONFORMIDAD DEL SERVICIO` (`FORMULARIO_TEMA_ITEMS_CONFIG`,
  macro `CONFSERV`), habilitada para servicios de sepelio (`INCLUIR_SERVICIOS_SEPELIOS=1`), de alta
  manual (no se adjunta sola a cada servicio nuevo).
- 10 temas/preguntas nuevos (`TEMAS` + `ITEMS_TEMAS` + `FORMULARIO_TEMAS_ITEMS_TEMAS`): Primer
  contacto, Información y cobertura, Trato y respeto, Choferes, Personal de sala, Limpieza y
  Mantenimiento, Acompañamiento, Inconvenientes, Mejora, Destacado — 6 de respuesta cerrada tipo
  `Menu` contra el catálogo de escalas, 1 `Lógico` (Sí/No) y 2 `Memo` (texto libre).
- Sin cambios de código: no se toca ningún control, evento ni JS de `formulario_servicio_sepelios`
  (100385004) ni de `generador_automatico_formularios` (1000010306) — el motor ya interpreta estos
  `TIPO` de ítem.

## Capabilities

### New Capabilities
- `formulario_servicio_sepelios/encuesta-conformidad-servicio`: nueva plantilla de encuesta de
  conformidad (temas, preguntas y catálogo de escalas de respuesta cerrada) disponible para
  servicios de sepelio dentro del sistema de checklists dinámicos.

### Modified Capabilities
(ninguna — no cambia el comportamiento de ningún formulario ni capability existente, solo se
agrega catálogo/datos nuevos)

## Impact

- **Código/formulario afectado**: ninguno. `100385004-formulario_servicio_sepelios` y
  `1000010306-generador_automatico_formularios` quedan sin cambios de control/evento — solo pasan a
  tener una plantilla más disponible vía datos de catálogo.
- **Tools MCP**: ninguna (no se crean/modifican controles ni eventos del IDE JK3).
- **Cambios de BD**: sí — 2 tablas nuevas (`ESCALAS_RESPUESTA_CERRADA`,
  `ESCALAS_RESPUESTA_CERRADA_OPC`) + inserts de catálogo en
  `FORMULARIO_TEMA_ITEMS_CONFIG`/`TEMAS`/`ITEMS_TEMAS`/`FORMULARIO_TEMAS_ITEMS_TEMAS` +
  `ESCALAS_RESPUESTA_CERRADA`/`ESCALAS_RESPUESTA_CERRADA_OPC`. SQL completo en
  `db-scripts/formulario_servicio_sepelios/pendientes/`, pendiente de confirmación del
  desarrollador antes de aplicarse (ninguno es destructivo sobre algo existente).
- **Dependencias nuevas**: ninguna (no se linkea ningún webservice/browser/reporte nuevo).
