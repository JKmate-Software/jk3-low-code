**Tarea JKmate:** #6403 — Archivar tarea no respeta solo "Finalizada" y frontend no valida RESULTADO del SP

## Why

Al intentar archivar una tarea del tablero `170421183-misTareas` que no está en estado `FINALIZADA`
(por ejemplo, en la columna "Finaliza desarrollo"), el procedure `CAMBIAR_ESTADO_ASIGNACION` rechaza
la operación (`RESULTADO = 0`) sin aplicar ningún cambio, pero el botón "Archivar" del modal de
detalle muestra igual un `BSNotify` de éxito porque el JS nunca chequea el campo `RESULTADO` devuelto.
El usuario cree que la tarea se archivó cuando en realidad sigue activa en el tablero. El pedido es
permitir archivar desde cualquier estado/columna y, en paralelo, blindar el frontend para que nunca
vuelva a mostrar éxito falso ante cualquier rechazo futuro del backend.

## What Changes

- **Backend**: relajar la validación de `CAMBIAR_ESTADO_ASIGNACION` que hoy exige
  `ESTADO_ASIGNACION = 'FINALIZADA'` para aceptar `P_NUEVO_ESTADO = 'ARCHIVADO'` — permitir archivar
  una tarea sin importar su estado actual.
- **Frontend**: corregir `CONTROL_FORM_17042395_CLICK.js` (botón "Archivar" del modal de detalle) para
  que solo dispare el `BSNotify` de éxito cuando `resultados[0].RESULTADO === 1`, y en caso de
  `RESULTADO === 0` muestre `resultados[0].MENSAJE_ERROR` con `BSNotify` de error, sin cerrar el modal
  ni recargar como si hubiera tenido éxito.

## Capabilities

### New Capabilities
- `misTareas/archivar-tarea-sin-restriccion-estado`: permitir archivar una tarea del tablero sin
  importar su estado/columna actual, y que el frontend del botón "Archivar" solo confirme éxito
  cuando el procedure realmente aplicó el cambio.

### Modified Capabilities
(ninguna — no existe spec previa que documente la restricción a "Finalizada" que se está relajando)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-17042395-CONTROL_FORM_17042395_CLICK.js`
    (botón "Archivar" del modal de detalle — único caller que no valida `RESULTADO`).
- **Tools MCP para el cambio estructural**: ninguna — es edición directa del `.js` de un evento ya
  existente (permitido sin tool, ver `CLAUDE.md`).
- **Cambios de BD**: sí — modificación del procedure existente `CAMBIAR_ESTADO_ASIGNACION` (quitar/
  relajar el bloque que exige `V_ESTADO_ACTUAL = 'FINALIZADA'` para `P_NUEVO_ESTADO = 'ARCHIVADO'`).
  El contrato de retorno `OK`/`RESULTADO`/`MENSAJE_ERROR` no cambia.
- **Dependencias nuevas a declarar en dependencias.json**: ninguna — `CAMBIAR_ESTADO_ASIGNACION` ya
  está linkeado en `dependencias/dependencias.json` de este formulario.
- **Consumidores de `CAMBIAR_ESTADO_ASIGNACION`** (ver `get_dependencies`, análisis de impacto por
  modificar un objeto existente):
  - `SET_ORDEN_KANBAN_ASIGNACION` (riesgo BAJO): lo invoca para el drag-and-drop entre columnas del
    kanban (incluido arrastrar una tarjeta a la columna "Archivado"). Solo cambia lógica interna de
    `CAMBIAR_ESTADO_ASIGNACION` (misma firma, mismos campos de salida) — al día de hoy, cuando el
    archivado es rechazado por este procedure, `SET_ORDEN_KANBAN_ASIGNACION` ignora el resultado
    (`OK`) y de todas formas reindexa la columna origen devolviendo `RESULTADO = 1`; el frontend
    (`persistirOrdenKanban`) ya compensa esto comparando `ESTADO_ASIGNACION_EFECTIVO` contra la
    columna destino y revirtiendo la tarjeta visualmente si no coinciden. Al relajar la validación,
    este camino simplemente deja de rechazar el archivado por drag-and-drop — sin necesidad de tocar
    `SET_ORDEN_KANBAN_ASIGNACION` ni su JS.
  - `170421183-17042395-CONTROL_FORM_17042395_CLICK.js` (botón "Archivar", riesgo ALTO hoy: no valida
    `RESULTADO`, es el síntoma reportado en la tarea) — corregido por este mismo change.
