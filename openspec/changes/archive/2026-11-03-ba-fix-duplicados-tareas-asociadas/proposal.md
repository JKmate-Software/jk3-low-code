**Tarea JKmate:** #6603 — Corregir duplicados en PROC_GET_TAREAS_ASOCIADAS y target blank en botón ver tarea (detalleTicketInterno)

## Why

El listado de tareas asociadas en `abm/detalleTicketInterno` muestra la misma tarea
(`COD_ASIGNACION_JK3`) repetida, porque `PROC_GET_TAREAS_ASOCIADAS` multiplica filas cuando el
responsable tiene más de un registro de `USUARIOS` vinculado al mismo `COD_DESARROLLADOR` (mismo
patrón ya corregido en `misTareas/mensajes-sin-duplicados`). Además, el botón "ver" de una tarea
navega reemplazando la página actual, por lo que el usuario pierde el contexto del ticket al querer
volver.

## What Changes

- `PROC_GET_TAREAS_ASOCIADAS` deja de devolver filas duplicadas por `COD_ASIGNACION_JK3`: cada tarea
  asociada aparece una única vez sin importar cuántos registros de `USUARIOS` compartan el mismo
  `COD_DESARROLLADOR` responsable.
- El botón/link "ver" de una tarea en `abm/detalleTicketInterno` abre en una pestaña nueva
  (`target="_blank"`) en vez de navegar en la misma pestaña.

## Capabilities

### New Capabilities
- `detalle_ticket_interno/tareas-asociadas-sin-duplicados`: cada tarea asociada al ticket aparece una
  única vez en el listado de `detalleTicketInterno`, sin duplicados por variantes de usuario/responsable.
- `detalle_ticket_interno/ver-tarea-asociada-pestana-nueva`: el botón "ver" de una tarea asociada abre
  en una pestaña nueva, preservando la página de detalle del ticket.

### Modified Capabilities
(ninguna — no hay spec existente para el listado de tareas asociadas de `detalleTicketInterno`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/<codProceso>-detalle_ticket_interno/` — evento(s) que
  listan/pintan la grilla de tareas asociadas y el botón "ver" (ver `AGENTS.md` del formulario para
  ubicar el control y evento puntual).
- **Tools MCP**: edición directa del `.js` del evento ya existente para el cambio de `target="_blank"`
  (no requiere `crear_evento_*`); el fix de `PROC_GET_TAREAS_ASOCIADAS` no toca estructura del
  formulario, así que no requiere tools de estructura (`crear_control`/`modificar_control`/etc.),
  salvo que la investigación en `design.md` encuentre lo contrario.
- **Cambios de BD**: sí — modificación de `PROC_GET_TAREAS_ASOCIADAS` (stored procedure existente).
  Script a `db-scripts/detalle_ticket_interno/pendientes/` por regla del repo (`CLAUDE.md`, sección
  "Seguridad de datos"), pendiente de confirmación del desarrollador.
- **Dependencias nuevas**: sin cambios de dependencias.json previstos (no se agrega webservice/browser/
  reporte nuevo).
- **Otros consumidores de `PROC_GET_TAREAS_ASOCIADAS`** (`JKMT_DONDE_SE_USA`): además de
  `abm/detalleTicketInterno`, el procedure también lo usa `abm/misTareas` (mismo patrón: listado de
  tareas asociadas vía `WebserviceJKMT.Ejecutar`) y aparece referenciado en `abm/pruebaAdjuntos`
  (formulario de prueba). Riesgo bajo: la corrección no cambia columnas de salida, solo elimina
  duplicados por `COD_ASIGNACION_JK3` — es una mejora también para esos consumidores, no un cambio de
  contrato.
