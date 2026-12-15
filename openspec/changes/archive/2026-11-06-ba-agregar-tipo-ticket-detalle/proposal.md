**Tarea JKmate:** #6669 -- Agregar Tipo de Ticket en detalleTicketInterno (visualizacion y edicion
en el modal de edicion). NOTA: el alcance original de la tarea pedía también mostrarlo (solo
lectura) en detalleTicket, pero se descartó en vivo con el desarrollador durante la implementación
-- ver "Decisión revisada" abajo.

## Why

Hoy el ticket solo tiene el campo "Tipo Sistema" (`RECLAMOS.TIPO_SISTEMA`). El catálogo
`TIPOS_TICKET` (ERROR, CONSULTA DE USO, PEDIDO DE MODIFICACION, CAPACITACION, PAGOS Y
FACTURACION, OTRO / SIN DETERMINAR) ya existe en la base y `PROC_GET_INFO_TICKET_PORTAL` ya
declara el parámetro de salida `TIPO_TICKET`, pero nunca se terminó de conectar: no hay columna
en `RECLAMOS` que lo referencie, el procedure nunca lo completa (queda `NULL`), y ninguna pantalla
lo muestra ni lo permite editar. El equipo de soporte necesita poder clasificar y ver el tipo de
ticket (distinto del tipo de sistema) en la vista interna (`detalleTicketInterno`).

### Decisión revisada: Tipo de Ticket NO se muestra en detalleTicket (vista cliente)

Durante la implementación se agregó la visualización de solo lectura en `abm/detalleTicket` (vista
cliente), siguiendo el alcance original de la tarea. El desarrollador indicó en vivo que el Tipo de
Ticket es información **interna** y no debe mostrarse en ningún formato en la vista de cliente. Se
revirtió esa visualización (control, JS y tests) -- ver `tasks.md` sección 4 (reescrita como
reversión) y el spec `detalle_ticket/tipo-de-ticket-visualizacion-edicion` (retirado). La única
pantalla con esta capability es `detalleTicketInterno`.

## What Changes

- Agregar a `RECLAMOS` una columna FK a `TIPOS_TICKET` (`COD_TIPO_TICKET`), siguiendo el mismo
  patrón que la columna `TIPO_SISTEMA` existente.
- Completar `PROC_GET_INFO_TICKET_PORTAL` para que el parámetro de salida `TIPO_TICKET` (ya
  declarado en el `RETURNS`) se complete con un JOIN contra `TIPOS_TICKET`.
- Mostrar "Tipo Ticket" en la información del ticket únicamente en `abm/detalleTicketInterno`
  (NO en `abm/detalleTicket` -- ver "Decisión revisada" arriba).
- Agregar el campo de edición "Tipo Ticket" (combo contra `TIPOS_TICKET` filtrando `ACTIVO=1`),
  obligatorio, en `detalleTicketInterno` (modal de edición), conviviendo con "Tipo Sistema".

## Capabilities

### New Capabilities
- `detalle_ticket_interno/tipo-de-ticket-visualizacion-edicion`: muestra y permite editar
  (obligatorio, en el modal de edición) el Tipo de Ticket en la vista interna del detalle de
  ticket.

### Retired Capabilities
- `detalle_ticket/tipo-de-ticket-visualizacion-edicion`: se implementó y se revirtió en la misma
  sesión de trabajo (ver "Decisión revisada" arriba) -- el Tipo de Ticket no se muestra en
  `detalleTicket` (vista cliente), es información interna.

### Modified Capabilities
(ninguna -- no se modifica el comportamiento de requirements ya documentados, se agrega
funcionalidad nueva sobre ambos formularios)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421168-detalleTicket/` -- NO afectado (ver "Decisión revisada" en Why): se
    agregó y luego se revirtió el control de visualización.
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/` -- agregar control de visualización y campo de
    edición "Tipo Ticket" en el modal de edición.
- **Tools MCP para el cambio estructural**: `crear_control` (combo "Tipo Ticket", solo en
  `detalleTicketInterno`), `modificar_control` para la fila de visualización en ambos formularios
  y si hace falta reordenar el panel existente de "Tipo Sistema", `compilar_y_previsualizar` tras
  cada tanda de cambios.
- **Cambios de BD**:
  - Script DDL `ALTER TABLE RECLAMOS ADD COD_TIPO_TICKET ...` con su FK a `TIPOS_TICKET`, escrito
    en `db-scripts/detalleTicket/pendientes/` (confirmado con el desarrollador: ambos formularios
    comparten la misma tabla `RECLAMOS`, se centraliza en `detalleTicket` por ser el formulario
    público/punto de entrada).
  - Modificación del cuerpo de `PROC_GET_INFO_TICKET_PORTAL` (no crea un SP nuevo, modifica uno
    existente) -- igual debe pasar por `db-scripts/detalleTicket/pendientes/` y confirmación
    explícita antes de aplicarse.
  - Evaluar si conviene completar `COD_TIPO_TICKET = 9` (OTRO / SIN DETERMINAR) como default en
    los registros existentes de `RECLAMOS`, para no dejar el campo obligatorio vacío en tickets
    históricos (a definir en design.md).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna nueva de webservice/browser/
  reporte -- se modifica un webservice ya existente (el que expone `PROC_GET_INFO_TICKET_PORTAL`),
  ya linkeado en ambos formularios.
- **Consumidores existentes de `PROC_GET_INFO_TICKET_PORTAL`** (relevado con
  `JKMT_DONDE_SE_USA(PROCEDIMIENTO_IN => 'PROC_GET_INFO_TICKET_PORTAL')`): el cambio solo completa
  un parámetro de salida (`TIPO_TICKET`) que ya está declarado en el `RETURNS` (hoy siempre
  `NULL`) -- no agrega, quita ni renombra parámetros/campos, así que el riesgo es **BAJO** para
  todos los consumidores encontrados:
  - `abm/detalleTicket` (riesgo BAJO): formulario objetivo de este change.
  - `abm/detalleTicketInterno` (riesgo BAJO): formulario objetivo de este change.
  - `abm/agendaEvento` (riesgo BAJO): usa el webservice en `FORM_ONLOAD`/`FORM_SCRIPTS`, no
    debería verse afectado al solo dejar de recibir `NULL` en un campo que no lee.
  - `abm/agendaEventoTickets` (riesgo BAJO): ídem.
  - `abm/agendaEventoTicketsErr` (riesgo BAJO): ídem.
  - `abm/emisioncomprobantev2` (riesgo BAJO): ídem, en `FORM_SCRIPTS`.
  - `abm/pruebaAdjuntos` (riesgo BAJO): ídem.
