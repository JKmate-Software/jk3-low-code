# detalle_ticket/overlay-carga-componentes Specification

## Purpose

Uso del overlay de carga compartido de "Portal de Tickets" en los componentes de
`abm/detalleTicket` que invocan un webservice (on-load y en sus recargas posteriores), acotado al
contenedor de ese componente.

## ADDED Requirements

### Requirement: Overlay de carga en el chat de mensajes
La función `recargarMensajes()` de `170421168-FORM_SCRIPTS.js` (invocada desde
`170421168-FORM_ONLOAD` y re-invocada al abrir la agenda del ticket) SHALL mostrar el overlay de
carga compartido (`portal_de_tickets/componente-loading-reutilizable`) acotado a
`#contenedor-mensajes` antes de invocar `PROC_GET_HITOS_TICKET_PORTAL`, y SHALL ocultarlo cuando
`renderizarChatCompleto()` resuelve (éxito o error). La llamada en paralelo a
`PROC_GET_ADJUNTOS_TICKET_PORTAL` (que parchea adjuntos in-place sobre mensajes ya renderizados, vía
`parchearAdjuntosRenderizados()`) no lleva overlay propio -- cada adjunto pendiente ya muestra su
propio loader puntual (`construirBloqueAdjunto()`).

#### Scenario: Carga inicial del chat
- **WHEN** se abre `abm/detalleTicket` y el evento `170421168-FORM_ONLOAD` invoca
  `recargarMensajes()`
- **THEN** el overlay de carga compartido queda visible sobre `#contenedor-mensajes` hasta que
  `renderizarChatCompleto()` termina de pintar el resultado

### Requirement: Overlay de carga en el presupuesto asociado
La función `recargarPresupuesto()` SHALL mostrar el overlay de carga compartido acotado a
`#contenedor-presupuesto` antes de invocar `PROC_GET_PRES_TICKET_PORTAL`, y SHALL ocultarlo cuando
`cargarPresupuesto()` resuelve (éxito o error).

#### Scenario: Carga del presupuesto asociado
- **WHEN** se abre `abm/detalleTicket` y el evento `170421168-FORM_ONLOAD` invoca
  `recargarPresupuesto()`
- **THEN** el overlay de carga compartido queda visible sobre `#contenedor-presupuesto` hasta que
  la llamada resuelve

### Requirement: Overlay de carga en la información de agenda
La función `recargarInformacionAgenda()` (invocada desde `170421168-FORM_ONLOAD` y re-invocada al
abrir el modal de agenda) SHALL mostrar el overlay de carga compartido acotado a `#agenda-lista`
antes de invocar `PROC_GET_AGENDAS_TICKET_ADMIN`, y SHALL ocultarlo cuando
`cargarInformacionAgenda()` resuelve (éxito o error).

#### Scenario: Carga de la información de agenda
- **WHEN** se abre `abm/detalleTicket` y el evento `170421168-FORM_ONLOAD` invoca
  `recargarInformacionAgenda()`
- **THEN** el overlay de carga compartido queda visible sobre `#agenda-lista` hasta que la llamada
  resuelve

#### Scenario: Los 3 componentes cargan de forma independiente
- **WHEN** se abre `abm/detalleTicket` y el evento `170421168-FORM_ONLOAD` dispara sus llamadas de
  chat, presupuesto y agenda, resolviendo cada una en un momento distinto
- **THEN** cada uno de los 3 componentes oculta su propio overlay apenas resuelve su llamada
  correspondiente, sin esperar a que las demás terminen

### Requirement: Sin overlay en el panel de información del ticket
El panel de información del ticket (título, badges de estado/prioridad/tipo/asignado, pintado por
`recargarInfoTicket()`/`PROC_GET_INFO_TICKET_PORTAL`) SHALL NO llevar overlay de carga en este
change: sus controles no comparten un contenedor propio en el DOM actual (están sueltos como
columnas individuales de la fila superior del formulario), y agregar uno requeriría una
modificación estructural fuera de alcance (edición de eventos JS ya existentes únicamente).

#### Scenario: Carga de la información del ticket sin overlay
- **WHEN** se abre `abm/detalleTicket` y el evento `170421168-FORM_ONLOAD` invoca
  `recargarInfoTicket()`
- **THEN** el título y los badges de estado/prioridad/tipo/asignado se actualizan sin mostrar
  ningún overlay de carga compartido
