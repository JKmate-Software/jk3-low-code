**Tarea JKmate:** #6308 — Detalle de ticket: título con nro formateado, descripción con empresa (solo interno), quitar badges

## Why

El título de `detalleTicket`/`detalleTicketInterno` no muestra el número de ticket, y debajo
aparecen badges de estado/prioridad/número que ya no se usan y recargan visualmente el encabezado.
Además, en la vista interna no hay forma rápida de ver a qué empresa/cliente pertenece el ticket sin
abrir el panel de información.

## What Changes

- El título de `detalleTicket` y `detalleTicketInterno` pasa a mostrar `"#T-<nro_ticket> <asunto>"`
  en vez de solo el asunto.
- En `detalleTicketInterno` se agrega, debajo del título, una línea de descripción con el nombre de
  la empresa/cliente del ticket (mismo estilo usado en otros ABMs para esa línea). En `detalleTicket`
  (vista cliente) esa línea NO se agrega.
- Se eliminan los controles de badge de número/estado/prioridad debajo del título en ambas pantallas
  (`nro-ticket-badge`, `estado-ticket-badge`, `prioridad-ticket-badge`).
- El stored procedure `PROC_GET_INFO_TICKET_PORTAL` se modifica para devolver también el nombre de la
  empresa/cliente del ticket (join contra `CLIENTES` por `COD_CLIENTE`), dato hoy no expuesto.

## Capabilities

### New Capabilities
- `detalle_ticket/encabezado-numero-y-sin-badges`: el título de la vista cliente muestra el número de
  ticket formateado y ya no muestra los badges debajo del título.
- `detalle_ticket_interno/encabezado-numero-empresa-y-sin-badges`: el título de la vista interna
  muestra el número de ticket formateado, se agrega debajo una línea con la empresa/cliente del
  ticket, y ya no muestra los badges debajo del título.

### Modified Capabilities
(ninguna — no hay specs existentes sobre el encabezado de estas pantallas)

## Impact

- **Código/formularios afectados**:
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`
    (función `cargarInformacionTicket`, control `titulo-detalle-ticket`).
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`
    (función `cargarInformacionTicket`, control `titulo-detalle-ticket`).
- **Tools MCP para el cambio estructural**: `eliminar_control` sobre `nro-ticket-badge`,
  `estado-ticket-badge`, `prioridad-ticket-badge` en ambos formularios; posible `crear_control` para
  el nuevo control de descripción de empresa en `detalleTicketInterno`; `compilar_y_previsualizar`
  obligatorio después de cualquier tanda de cambios estructurales.
- **Cambios de BD**: modificación del stored procedure `PROC_GET_INFO_TICKET_PORTAL` para agregar un
  campo de salida con el nombre de la empresa/cliente (join `CLIENTES` por `COD_CLIENTE`). Se redacta
  como script pendiente en `db-scripts/`, no se ejecuta directo (ver tasks.md).
- **Dependencias**: ninguna dependencia nueva a declarar — `PROC_GET_INFO_TICKET_PORTAL` ya está
  linkeado en ambos formularios.
- **Otros consumidores de `PROC_GET_INFO_TICKET_PORTAL`** (vía `JKMT_DONDE_SE_USA`, todos riesgo
  BAJO porque el cambio solo agrega una columna de salida nueva, sin quitar/renombrar/alterar
  ninguna existente): `abm/agendaEvento` (`FORM_ONLOAD`, `FORM_SCRIPTS`), `abm/agendaEventoTickets`
  (`FORM_ONLOAD`, `FORM_SCRIPTS`), `abm/agendaEventoTicketsErr` (`FORM_ONLOAD`, `FORM_SCRIPTS`),
  `abm/emisioncomprobantev2` (`FORM_SCRIPTS`), `abm/pruebaAdjuntos` (`FORM_ONLOAD`, `FORM_SCRIPTS`).
