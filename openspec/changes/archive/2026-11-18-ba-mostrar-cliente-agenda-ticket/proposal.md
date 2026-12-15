**Tarea JKmate:** #6838 -- Mostrar cliente en "mi agenda" y usuario solo cuando corresponda en modo ticket (agendaEventoTickets)

## Why

En `abm/agendaEventoTickets`, la línea de "responsable" de cada evento del calendario siempre
muestra el nombre de la agenda/usuario, sin importar el contexto. Fuera del contexto de un ticket
(vista "mi agenda" del sidebar) ese dato es redundante -- el operador ya sabe de qué agenda se
trata -- y lo que necesita ver es a qué cliente corresponde el evento. Dentro del contexto de un
ticket (`detalleTicketInterno`), el nombre de la agenda solo aporta valor cuando el evento pertenece
a OTRA agenda del cliente (para distinguir de quién es); en los eventos propios es ruido. Hoy no se
distingue ninguno de estos dos casos, y además hay un caso reportado donde `CLIENTE_RECLAMO`/
`COD_RECLAMO` llegan `null` en un evento que debería tenerlos resueltos.

## What Changes

- En `mapearEventos()`, exponer el flag `marcadoComoCliente` (ya calculado internamente) en
  `extendedProps`, para que `pintarContenidoEvento()` pueda decidir con ese dato qué texto mostrar.
- En `pintarContenidoEvento()`, reemplazar el uso incondicional de `responsableTexto` por una
  decisión según contexto:
  - Sin contexto de ticket (`_codClienteTicket` no seteado, incluye ver la agenda de otro usuario
    desde `GRIDAGENDAS`): mostrar `clienteReclamo` en el bloque donde hoy se muestra el responsable,
    cuando exista; si no hay cliente (evento libre, sin ticket asociado), no mostrar nada en ese
    bloque (comportamiento actual para ese caso).
  - Con contexto de ticket (`_codClienteTicket` seteado): nunca mostrar `clienteReclamo`. Si el
    evento es propio (`marcadoComoCliente` false), ocultar el bloque de responsable. Si el evento es
    de otra agenda del cliente (`marcadoComoCliente` true), mostrar `responsableTexto`.
- Investigar por qué `CLIENTE_RECLAMO`/`COD_RECLAMO` llegan `null` en el caso reportado (evento sin
  ticket asociado cuyo `COD_RECLAMO` real existe) y corregir el stored procedure de origen
  (`PROC_GET_EVT_X_USU_TICKETS`) si el join a `RECLAMOS`/`CLIENTES` no está resolviendo el dato
  cuando corresponde.

## Capabilities

### New Capabilities

(ninguna -- este change no introduce un concepto de negocio nuevo, ajusta el comportamiento ya
cubierto por `jerarquia-visual-contenido-evento`)

### Modified Capabilities

- `agendaEventoTickets/jerarquia-visual-contenido-evento`: el requirement "Distribución del
  contenido del evento en el calendario" fija hoy que la línea de responsable siempre muestra el
  nombre de la agenda. Pasa a mostrar condicionalmente cliente, responsable u ocultarse, según si
  hay contexto de ticket y si el evento es propio o de otra agenda del cliente.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`
  -- funciones `mapearEventos()` (línea ~110-159, exponer `marcadoComoCliente` en `extendedProps`) y
  `pintarContenidoEvento()` (línea ~681-702, lógica de qué texto pintar en `.fc-event-responsable`).
- **Tools MCP**: ninguna -- es edición directa de un evento ya existente (`eventos/*.js`), según
  CLAUDE.md del repo no requiere `crear_evento_*`. Sí corresponde correr
  `compilar_y_previsualizar` al terminar, por la regla de este repo de compilar incluso tras editar
  solo el `.js` de un evento existente.
- **Cambios de BD**: posible modificación de `PROC_GET_EVT_X_USU_TICKETS` (stored procedure Firebird)
  si se confirma que el join a `RECLAMOS`/`CLIENTES` no resuelve `CLIENTE_RECLAMO`/`COD_RECLAMO`
  cuando el evento tiene un ticket asociado real. Si aplica, el script va a
  `db-scripts/agendaEventoTickets/pendientes/` y requiere confirmación explícita del desarrollador
  antes de ejecutarse.
- **Dependencias nuevas**: ninguna -- los webservices/procedures involucrados
  (`PROC_GET_EVT_X_USU_TICKETS`, `PROC_GET_EVTOS_X_CLIENTE`, `PROC_GET_EVENTO_X_CODIGO`) ya están
  declarados en `dependencias/dependencias.json` del formulario.
