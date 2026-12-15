**Tarea JKmate:** #6475 -- agendaEventoTickets: cliente no visible en modal de evento + refactor FORM_SCRIPTS.js

## Why

En `abm/agendaEventoTickets`, al abrir el modal de detalle de un evento el campo `#txtClienteTicket`
queda vacío: `mostrarOrigenEvento()` recibe `extendedProps.clienteReclamo`, que sale de
`evento.CLIENTE_RECLAMO` en `mapearEventos()`, pero ni `PROC_GET_EVTOS_X_USUARIO` ni
`PROC_GET_EVTOS_X_CLIENTE` devuelven ninguna columna de cliente en su `RETURNS` (solo
`COD_RECLAMO`). Además, `FORM_SCRIPTS.js` concentra en un único closure de ~800 líneas la
inicialización de FullCalendar, la lógica del modal, las llamadas a webservices y el manejo de
agendas/asistentes, con duplicación entre los payloads de `PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO`
y un patrón de sincronización por contador repetido dos veces de forma frágil -- dificultando corregir
el bug con confianza de no romper nada más.

## What Changes

- Agregar a `PROC_GET_EVTOS_X_USUARIO`, `PROC_GET_EVTOS_X_CLIENTE` y, si corresponde,
  `PROC_GET_EVTOS_X_USU_CLIENTE`, una columna con el nombre/razón social del cliente asociado al
  reclamo del evento (vía join a `RECLAMOS`/`CLIENTES` por `COD_RECLAMO`).
- Mapear ese nuevo campo en `mapearEventos()` y propagarlo a `extendedProps.clienteReclamo` para que
  `mostrarOrigenEvento()` lo muestre en `#txtClienteTicket`.
- Verificar si `PROC_GET_EVTOS_X_USU_CLIENTE` (usado en el código pero ausente de
  `dependencias/dependencias.json`) debe linkearse como dependencia del formulario.
- Refactor interno de `eventos/170421186-FORM_SCRIPTS.js`: separar inicialización de FullCalendar,
  lógica del modal de evento, llamadas a webservices y manejo de agendas/asistentes; reducir
  duplicación entre los payloads de `PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO`; consolidar el
  patrón de sincronización por contador en una única utilidad. Sin cambios de comportamiento visual
  ni funcional observable (el refactor no introduce ni modifica requisitos de spec).

## Capabilities

### New Capabilities
- `agendaEventoTickets/cliente-visible-modal-detalle-evento`: al abrir el modal de detalle de un
  evento ligado a un ticket con cliente resuelto, el nombre del cliente se muestra en
  `#txtClienteTicket`.

### Modified Capabilities
(ninguna -- el refactor de `FORM_SCRIPTS.js` no cambia comportamiento observable de las capabilities
ya documentadas, como `pintar-eventos-cliente-ticket` o `jerarquia-visual-contenido-evento`; deben
seguir pasando tal cual están especificadas.)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/abm-agendaEventoTickets/` (formulario
  `170421186-agendaEventoTickets`), archivo `eventos/170421186-FORM_SCRIPTS.js` (funciones
  `mapearEventos()`, `mostrarOrigenEvento()`, `cargarContactoTicket()`, `obtenerEventos()`,
  `abrirModalEditarEvento()`, handler de `#btnGuardarEvento`).
- **Tools MCP**: no se crean/modifican controles, columnas de grilla ni eventos nuevos -- el código
  JS de eventos ya existentes se edita directo en `eventos/`. Si al verificar
  `PROC_GET_EVTOS_X_USU_CLIENTE` resulta que falta linkearlo, se usa `linkear_webservice_formulario`
  tras confirmación explícita (ver regla de dependencias faltantes en `CLAUDE.md`).
- **Cambios de BD**: ALTER a `PROC_GET_EVTOS_X_USUARIO` y `PROC_GET_EVTOS_X_CLIENTE` (agregar columna
  de cliente en `RETURNS`) y posiblemente `PROC_GET_EVTOS_X_USU_CLIENTE` -- el/los script(s) se
  escriben en `db-scripts/agendaEventoTickets/pendientes/` y quedan pendientes de confirmación
  explícita del desarrollador antes de aplicarse (ver `db-scripts/README.md`).
- **Dependencias**: posible dependencia faltante por declarar, `PROC_GET_EVTOS_X_USU_CLIENTE`, sujeta
  a confirmación (ver más arriba).
- **Consumidores existentes de los SPs modificados** (vía `JKMT_DONDE_SE_USA`, evidencia de texto, no
  dependencia estructural garantizada): agregar una columna de salida nueva es riesgo BAJO según la
  matriz de impacto, pero se dejan anotados por completitud:
  - `PROC_GET_EVTOS_X_USUARIO` (riesgo BAJO): usado también por `abm/agendaEvento` y
    `abm/agendaEventoTicketsErr` -- ninguno estaba contemplado en el alcance original de la tarea;
    al agregar la columna de cliente ambos formularios reciben el campo nuevo sin romper su
    comportamiento actual (no lo leen hoy).
  - `PROC_GET_EVTOS_X_CLIENTE` (riesgo BAJO): usado únicamente por `abm/agendaEventoTickets`, sin
    consumidores adicionales.
  - `PROC_GET_EVTOS_X_USU_CLIENTE` (riesgo BAJO, si se modifica): usado también por
    `abm/agendaEventoTicketsErr`, además de `abm/agendaEventoTickets`.
