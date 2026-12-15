## Why

En el modal "Editar información" de `abm/detalleTicketInterno`, el combo `select-estado` se precarga
con un resultado equivocado — y a veces desactivado — porque `PROC_GET_INFO_TICKET_PORTAL` devuelve en
su campo `COD_ESTADO` el `COD_ESTADO_RECLAMO` (tabla `ESTADOS_RECLAMOS`), mientras que el combo espera
un `COD_RESULTADO_RECLAMO` (tabla `RESULTADOS_RECLAMOS`) — dos espacios de ID distintos que solo
coinciden por casualidad numérica. Si el programador guarda sin tocar ese campo (el combo ya lo
muestra "seleccionado"), el ticket pasa silenciosamente a ese resultado incorrecto. Reproducido en
DESARROLLO con el reclamo 74825: estado real "NUEVO", resultado vigente real 11 ("PARA REVISAR",
activo) → tras abrir y guardar el modal sin tocar el campo, quedó en el resultado 4 ("INICIADO Y EN
TRÁMITE", desactivado). Surgió durante la verificación manual del change
`flcd-fix-hito-asignacion-ticket-portal` (ya archivado), que tocó este mismo formulario.

`abm/detalleTicket` también consume `PROC_GET_INFO_TICKET_PORTAL`, pero su modal de edición
(`FORM_ONLOAD.js:36-47`) no tiene `select-estado` ni ningún control de estado/resultado — solo
prioridad, tipo y asignado — así que el bug no existe ahí: confirmado al revisar el código del
formulario durante `jkmate-apply` de este mismo change.

## What Changes

- `PROC_GET_INFO_TICKET_PORTAL`: agrega un campo de salida nuevo, `COD_RESULTADO_RECLAMO_VIGENTE`, con
  el `D.COD_RESULTADO_RECLAMO` de la última fila de `DET_RECLAMOS_CLIENTES` del ticket (la misma fila
  que ya usa el `JOIN` existente contra `DET_RECLAMOS_CLIENTES`/`RESULTADOS_RECLAMOS`/
  `ESTADOS_RECLAMOS` para calcular `ER.ESTADO`). No se toca el campo `COD_ESTADO` existente (sigue
  siendo `ER.COD_ESTADO_RECLAMO`): otros consumidores del procedure
  (`abm/detalleTicket`, `abm/agendaEvento`, `abm/agendaEventoTickets`, `abm/agendaEventoTicketsErr`,
  `abm/emisioncomprobantev2`, `abm/pruebaAdjuntos`) no usan el campo nuevo ni ven afectado ninguno de
  los existentes — agregar un campo nuevo evita cualquier riesgo sobre ellos.
- `FORM_ONLOAD.js` de `abm/detalleTicketInterno`: el
  `if (datos.ESTADO) JKSelectInstances['select-estado'].selectItem(datos.COD_ESTADO, datos.ESTADO)`
  pasa a usar `datos.COD_RESULTADO_RECLAMO_VIGENTE` como clave (`datos.ESTADO` sigue siendo la
  etiqueta visible, sin cambios). `abm/detalleTicket` no se toca: no tiene este control.

## Capabilities

### New Capabilities
- `detalle_ticket_interno/preseleccion-resultado-edicion-ticket`: qué valor debe preseleccionar el
  combo de estado/resultado al abrir el modal de edición de un ticket.

### Modified Capabilities
(ninguna: no hay spec previa de este mecanismo en `openspec/specs/`)

## Impact

- **Código/BD**:
  - `PROC_GET_INFO_TICKET_PORTAL` (procedure Firebird) — agrega columna de salida
    `COD_RESULTADO_RECLAMO_VIGENTE`. Script en
    `db-scripts/detalleTicketInterno/pendientes/`.
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_ONLOAD.js` — edición directa
    del evento existente.
- **Tools MCP**: ninguna para el procedure (vía `db-scripts/` + `firebird-desarrollo`). Para el JS:
  edición directa del `.js` existente, seguida de `compilar_y_previsualizar` del formulario.
- **Dependencias**: ninguna nueva.
- **Cambios de esquema**: ninguno (no se toca ninguna tabla).
- **Consumidores afectados** (vía `JKMT_DONDE_SE_USA`, riesgo BAJO en todos — se agrega un campo de
  salida, no se modifica ninguno existente):
  - `abm/detalleTicketInterno` (`FORM_ONLOAD`, `FORM_SCRIPTS`) — pasa a usar el campo nuevo; es donde
    se originó el caso 74825.
  - `abm/detalleTicket` (`FORM_ONLOAD`, `FORM_SCRIPTS`) — consume el procedure pero no tiene
    `select-estado`; no se toca, riesgo BAJO (ignora el campo nuevo).
  - `abm/agendaEvento`, `abm/agendaEventoTickets`, `abm/agendaEventoTicketsErr`,
    `abm/emisioncomprobantev2`, `abm/pruebaAdjuntos` (consumen `PROC_GET_INFO_TICKET_PORTAL` pero no
    se tocan en este change) — no están tomados en esta instancia, no se pudo revisar su JS; riesgo
    BAJO porque solo se agrega una columna, ninguna existente cambia de significado.
