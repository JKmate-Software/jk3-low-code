**Tarea JKmate:** #6420 -- Boton "Agendar" en misTareas (detalle de tarea) - extender agendaEventoTickets para soportar tareas ademas de tickets

## Why

Hoy solo se puede agendar un evento de calendario desde el detalle de un ticket
(`abm/detalleTicketInterno`), porque `EVENTOS` y el mecanismo de agenda compartido
(`abm/agendaEventoTickets`, `PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO`) solo conocen
`COD_RECLAMO`. Un desarrollador que quiere agendar un evento ligado a una tarea interna
(`abm/misTareas`) no tiene esa opción, y debe recurrir a agendarlo sin vínculo o forzarlo
contra un ticket que puede no existir.

## What Changes

- Se agrega una columna nueva `COD_ASIGNACION_JK3` (nullable, FK a la tabla de asignaciones que
  usa `misTareas`) a la tabla `EVENTOS`, análoga e independiente de `COD_RECLAMO`, para asociar
  un evento a una tarea en vez de (o además de, aunque el caso de uso real es excluyente) un
  ticket.
- `PROC_GRABAR_EVENTO` y `PROC_MODIFICAR_EVENTO` aceptan el nuevo parámetro `COD_ASIGNACION_JK3`
  opcional; cuando el evento está asociado a una tarea, NO se dispara la rama de lógica
  específica de tickets (macros `TICKAGEND`/`CATMENTICK`, inserción en
  `MENSAJES_CLIENTES`/`DET_RECLAMOS_CLIENTES`).
- El procedure que alimenta el calendario (`PROC_GET_EVTOS_X_USUARIO`) agrega
  `COD_ASIGNACION_JK3` al select, para que el frontend pueda distinguir el origen de cada evento.
- `abm/agendaEventoTickets` (`eventos/170421186-FORM_SCRIPTS.js`) acepta un nuevo parámetro de
  querystring para el identificador de tarea (análogo a `nroTicket`), precarga el
  título/descripción del evento nuevo con datos de la tarea, y el calendario muestra en una
  misma vista eventos de ticket y de tarea, diferenciados visualmente (título/color) y con
  click-through al destino correcto (`detalleTicketInterno` vs. `misTareas`).
- `abm/misTareas` agrega un botón "Agendar" en el panel de acciones del detalle de tarea, que
  abre una modal nueva (análoga a `#modal-agenda` de `detalleTicketInterno`) con un iframe a
  `abm/agendaEventoTickets` pasando el identificador de la tarea actual.

## Capabilities

### New Capabilities
- `agendaEventoTickets/soporte-eventos-tarea`: soporte en el formulario de agenda (y en
  `EVENTOS`/`PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO`/`PROC_GET_EVTOS_X_USUARIO`) para
  eventos asociados a una tarea (`COD_ASIGNACION`) en vez de a un ticket, incluyendo su
  convivencia visual con los eventos de ticket en el mismo calendario.
- `misTareas/agendar-evento-tarea`: botón "Agendar" + modal con iframe embebido a
  `abm/agendaEventoTickets` en el panel de acciones del detalle de tarea de `abm/misTareas`.

### Modified Capabilities
<!-- Ninguna: las capabilities existentes de agendaEventoTickets (panel-unificado-calendario,
     vista-embebida-modoabm, apertura-ticket-ventana-nueva, color-evento-ticket-finalizado,
     intervalo-slots-agenda, resaltar-fin-de-semana-calendario, overlay-carga-componentes) no
     cambian su comportamiento ya especificado: siguen aplicando igual para eventos de ticket.
     El comportamiento análogo para eventos de tarea es comportamiento nuevo, cubierto por la
     capability nueva de arriba. -->

## Impact

- **Código/formulario afectado**:
  - `abm/agendaEventoTickets` (`170421186-agendaEventoTickets`): `eventos/170421186-FORM_SCRIPTS.js`
    (lectura de querystring, `mapearEventos`, grabado/edición de evento, click-through).
  - `abm/misTareas` (`170421183-misTareas`): nuevo control de botón + modal en el detalle de
    tarea, nuevo evento de control para abrir la modal.
  - `abm/detalleTicketInterno` (`170421176-detalleTicketInterno`): formulario de referencia,
    no se modifica.
- **Tools MCP para el cambio estructural**: `crear_control`/`modificar_control` en `misTareas`
  para el botón y la modal nueva; `crear_evento_control` para el handler del botón; edición
  directa de `eventos/170421186-FORM_SCRIPTS.js` (evento ya existente) para extender
  `agendaEventoTickets`.
- **Cambios de BD**: ALTER TABLE `EVENTOS` (agregar `COD_ASIGNACION_JK3` nullable + su FK a la
  tabla de asignaciones que usa `misTareas`); ALTER PROCEDURE sobre `PROC_GRABAR_EVENTO`,
  `PROC_MODIFICAR_EVENTO` y `PROC_GET_EVTOS_X_USUARIO`. Los scripts correspondientes se
  redactan en `db-scripts/agendaEventoTickets/pendientes/` (el formulario toca varios
  formularios; se eligió `agendaEventoTickets` porque es donde vive la tabla `EVENTOS` y los
  procedures compartidos -- confirmar con el desarrollador si prefiere otra ubicación) y
  requieren confirmación explícita antes de ejecutarse.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna anticipada -- `misTareas`
  ya debería declarar `agendaEventoTickets` como browser/webservice embebido si no lo hace
  (verificar al implementar; si falta, se linkea a pedido con confirmación explícita, no
  automáticamente).
