## Why

El sistema tiene ~1500 formularios/procesos en total. De esos, ~800 tienen registro de ayuda asistida
cargado en `AYUDAS_ASISTIDAS_JK3` y todavía no tienen documentación de HelpDesk. El skill
`jkmate-document-form-ayuda` ya sabe generar y publicar la guía usuario + guía técnica de **un**
formulario a partir de ese registro, pero documentar los 800 en una sola conversación no es viable
(límite de contexto, tiempo, y riesgo de cortes a mitad de camino). Hace falta un proceso que se
pueda retomar de conversación en conversación, sin perder qué ya se hizo, sin re-documentar de cero
los formularios que ya tienen guía (hasta ~20 casos conocidos, previos a este esfuerzo de lotes), y
sin saltear ninguno del universo de ~800.

**Fuera de alcance**: los ~700 formularios restantes del sistema que no tienen ningún registro en
`AYUDAS_ASISTIDAS_JK3` no forman parte de este universo. No tener ayuda asistida cargada es un
problema distinto — este change no los releva, no los detecta ni los marca de ninguna forma.

## What Changes

- Se agrega un archivo de seguimiento persistente en `docs/` que lista, por cada `codProceso` con
  registro en `AYUDAS_ASISTIDAS_JK3` (no por todo formulario del sistema), su estado de documentación
  (`pendiente` / `hecho` / `ya_existia`) respecto del esfuerzo de documentación masiva vía ayuda
  asistida.
- Se define un procedimiento repetible de "lote": obtener el universo completo de procesos con
  registro en `AYUDAS_ASISTIDAS_JK3` (vía `query_database`), calcular contra el seguimiento cuáles
  siguen `pendiente`, invocar `jkmate-document-form-ayuda` sobre un lote acotado de esos, y actualizar
  el seguimiento formulario por formulario a medida que cada uno termina (no recién al final del
  lote), para tolerar que la conversación se corte a mitad de lote sin perder el progreso ya hecho.
- Se define un paso de detección inicial (antes del primer lote) para identificar los formularios que
  ya podrían tener documentación publicada en el HelpDesk desde antes de este esfuerzo, y marcarlos
  `ya_existia` en el seguimiento en vez de volver a generarlos.
- No se modifica el skill `jkmate-document-form-ayuda` ni ningún formulario, browser, webservice o
  reporte — este change es puramente el proceso/tracking que orquesta invocaciones repetidas de un
  skill que ya existe.

## Capabilities

### New Capabilities
- `documentacion_masiva_ayuda/seguimiento-lotes-documentacion`: define el archivo de seguimiento
  persistente (ubicación, formato, estados posibles), el procedimiento de lote (universo → pendientes
  → invocación del skill → actualización incremental), y el paso de detección de documentación
  preexistente antes del primer lote.

### Modified Capabilities
(ninguna — no se modifica el comportamiento de ningún formulario ni del skill
`jkmate-document-form-ayuda` existente)

## Impact

- **Código/formulario afectado**: ninguno. No se toca ningún `JK3-ADA/Forms/<codProceso>-<nombre>/`.
- **Tools MCP**: ninguna tool de estructura (`crear_*`/`modificar_*`). Se usa `query_database`
  (solo lectura, para relevar el universo de `AYUDAS_ASISTIDAS_JK3`) y las tools del MCP de
  documentación que ya usa `jkmate-document-form-ayuda` (`importar_articulo_helpdesk`,
  `detalle_articulo_helpdesk`, `listar_versiones_articulo_helpdesk`) — no son dependencias nuevas.
- **Cambios de BD**: sin cambios de esquema. No hay DDL ni INSERT — solo lectura de
  `AYUDAS_ASISTIDAS_JK3` vía `query_database`.
- **Dependencias nuevas**: ninguna a declarar en `dependencias/dependencias.json` (no aplica, no es
  un formulario).
- **Archivos nuevos**: un archivo de seguimiento dentro de `docs/` (ubicación y formato exactos se
  definen en `design.md`).
- **Fuera de alcance**: los formularios del sistema sin ningún registro en `AYUDAS_ASISTIDAS_JK3`
  (~700 de los ~1500 totales). No se relevan, no entran al seguimiento, no se marcan `pendiente` ni
  de ninguna otra forma — es trabajo futuro aparte, no de este change.
