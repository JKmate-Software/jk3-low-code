**Tarea JKmate:** #6829 -- Permitir editar el proceso asociado en el modal "Editar informacion" de detalleTicketInterno

## Why

El modal "Editar informacion" de `abm/detalleTicketInterno` permite editar prioridad, usuario
asignado, tipo de sistema, estado y tipo de ticket, pero no el proceso de sistema asociado
(`COD_PROCESO_SISTEMA`). Hoy ese dato solo se puede fijar por otra vía, obligando a salir del
modal para corregirlo. `abm/misTareas` ya resuelve el mismo problema con un select sobre
`PROC_GET_PROCESO_SISTEMA_TODOS` en su modal de crear tarea, así que conviene replicar ese
mecanismo acá en vez de inventar uno nuevo.

## What Changes

- Agregar un select "Proceso sistema" (control tipo 17, dataset `PROC_GET_PROCESO_SISTEMA_TODOS`,
  clave `COD_PROCESO_SISTEMA`, descripción `PROCESO`) dentro de `modal-editar-informacion` en
  `abm/detalleTicketInterno`, igual al `selProcesoSistemaTarea` de `abm/misTareas`.
- Modificar `PROC_GET_INFO_TICKET_PORTAL` para que devuelva el `COD_PROCESO_SISTEMA`/`PROCESO`
  actual del ticket, de forma que el select se precargue al abrir el modal.
- Modificar `PROC_INS_MEN_TICKET_PORTAL` para que acepte el nuevo parámetro de proceso de sistema
  y lo persista al guardar.
- Actualizar `170421176-FORM_ONLOAD.js` (precarga del select) y
  `170421176-17042249-BTN_GUARDAR_INFO_CLICK.js` (envío del nuevo parámetro al guardar).

## Capabilities

### New Capabilities
- `detalle_ticket_interno/proceso-sistema-editable-modal-informacion`: permite ver y editar el
  proceso de sistema asociado a un ticket desde el modal "Editar informacion".

### Modified Capabilities
(ninguna — no existe spec previa sobre este campo en este modal)

## Impact

- **Formulario/código afectado**: `abm/detalleTicketInterno` (170421176-detalleTicketInterno) —
  control `modal-editar-informacion` (COD_PROCESO_SISTEMA_CONTROL 17042245), evento
  `170421176-FORM_ONLOAD.js` y evento `170421176-17042249-BTN_GUARDAR_INFO_CLICK.js`.
- **Tools MCP para el cambio estructural**: `crear_control` (nuevo select dentro del modal) +
  `compilar_y_previsualizar` tras cada tanda de cambios de estructura; edición directa del `.js` de
  los eventos ya existentes (FORM_ONLOAD y BTN_GUARDAR_INFO_CLICK).
- **Cambios de BD**: sí — modificación de `PROC_GET_INFO_TICKET_PORTAL` (agrega salida
  `COD_PROCESO_SISTEMA`/`PROCESO`) y de `PROC_INS_MEN_TICKET_PORTAL` (agrega parámetro de entrada
  de proceso de sistema). Ambos cambios van como script en
  `db-scripts/detalleTicketInterno/pendientes/`, sujeto a confirmación explícita del desarrollador
  antes de ejecutarse (ver regla de seguridad de datos en `CLAUDE.md`).
- **Dependencias nuevas a declarar**: ninguna — el formulario ya debería tener linkeados los
  webservices que exponen `PROC_GET_INFO_TICKET_PORTAL` y `PROC_INS_MEN_TICKET_PORTAL`; no se usa
  ningún webservice/browser/reporte nuevo (`PROC_GET_PROCESO_SISTEMA_TODOS` ya está linkeado en
  `abm/misTareas`, pero hay que verificar si `abm/detalleTicketInterno` ya lo tiene o si hace falta
  linkear/crear su propio webservice — confirmar con el desarrollador antes de linkear, según la
  regla de dependencias faltantes).
- **Consumidores existentes de los SP modificados** (relevado con `JKMT_DONDE_SE_USA`, búsqueda de
  texto sobre el último JS guardado de cada evento — puede traer falsos positivos y no ve
  versiones anteriores):
  - `PROC_GET_INFO_TICKET_PORTAL` (se le agrega la salida `COD_PROCESO_SISTEMA`/`PROCESO` — riesgo
    BAJO, agregar campo de resultado no rompe consumidores existentes): usado en
    `abm/agendaEvento` (`FORM_ONLOAD`, `FORM_SCRIPTS`), `abm/agendaEventoTickets` (`FORM_ONLOAD`,
    `FORM_SCRIPTS`), `abm/agendaEventoTicketsErr` (`FORM_ONLOAD`, `FORM_SCRIPTS`, `FORM_onLoad`),
    `abm/detalleTicket` (`FORM_ONLOAD`, `FORM_SCRIPTS`), `abm/detalleTicketInterno` (`FORM_ONLOAD`,
    `FORM_SCRIPTS` — el formulario de este change), `abm/emisioncomprobantev2` (`FORM_SCRIPTS`) y
    `abm/pruebaAdjuntos` (`FORM_ONLOAD`, `FORM_SCRIPTS`).
  - `PROC_INS_MEN_TICKET_PORTAL` (se le agrega un parámetro de entrada nuevo para
    `COD_PROCESO_SISTEMA` — riesgo ALTO, agregar parámetro de entrada): usado en
    `abm/detalleTicket` (`FORM_ONLOAD`, `FORM_SCRIPTS`), `abm/detalleTicketInterno`
    (`FORM_ONLOAD`, `FORM_SCRIPTS` — el formulario de este change) y `abm/pruebaAdjuntos`
    (`FORM_SCRIPTS`). **`abm/detalleTicket` y `abm/pruebaAdjuntos` no forman parte del alcance de
    este change** — al definir el nuevo parámetro en `db-scripts/`, debe quedar con un default que
    no rompa esas llamadas existentes que todavía no lo envían.
