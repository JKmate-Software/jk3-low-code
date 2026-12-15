# agenda_evento_tickets/finalizar-evento Specification

## Purpose

Permite al operador de la vista de coordinación marcar un evento como finalizado desde la modal de
detalle, y distingue visualmente en el calendario los eventos ya finalizados para que sepa que el
lugar/horario quedó disponible.

## Requirements

### Requirement: El botón "Finalizar evento" marca el evento como realizado
En la modal `#modalNuevoEvento` (HTML de `CONTROL_CALENDARIO_MODAL`), para un evento existente
(`_cod_evento_editar` no nulo) con `REALIZADO = 0`, en la vista de coordinación (`_es_cliente =
false`), SHALL mostrarse un botón `#btnFinalizarEvento`. Al hacer click, el formulario SHALL invocar
el webservice `PROC_FINALIZAR_EVENTO` con `COD_EVENTO = _cod_evento_editar`; si el resultado es
exitoso (`RESULTADO = 1`), SHALL cerrar la modal y recargar los eventos del calendario
(`cargarEventos()`).

#### Scenario: Coordinador finaliza un evento pendiente
- **WHEN** un usuario `DE_CREAR = 1` abre la modal de un evento existente con `REALIZADO = 0` y hace
  click en `#btnFinalizarEvento`
- **THEN** se invoca `PROC_FINALIZAR_EVENTO` con el `COD_EVENTO` del evento abierto; si devuelve
  `RESULTADO = 1`, la modal se cierra y el calendario recarga los eventos

#### Scenario: El webservice de finalizar devuelve error
- **WHEN** `PROC_FINALIZAR_EVENTO` devuelve `RESULTADO = 0`
- **THEN** el formulario muestra `MENSAJE_ERROR` con `BSAlert` y la modal permanece abierta, sin
  recargar el calendario

### Requirement: El botón "Finalizar evento" no está disponible cuando no corresponde
`#btnFinalizarEvento` SHALL permanecer oculto en los siguientes casos: al crear un evento nuevo
(`abrirModalNuevoEvento`, `_cod_evento_editar` nulo), para un evento que ya tiene `REALIZADO = 1`, y
en la vista cliente (`_es_cliente = true`).

#### Scenario: Alta de evento nuevo
- **WHEN** un usuario `DE_CREAR = 1` abre la modal para crear un evento nuevo
- **THEN** `#btnFinalizarEvento` permanece oculto

#### Scenario: Evento ya finalizado
- **WHEN** un usuario `DE_CREAR = 1` abre la modal de un evento existente con `REALIZADO = 1`
- **THEN** `#btnFinalizarEvento` permanece oculto

#### Scenario: Vista cliente
- **WHEN** un usuario vinculado a `CLIENTES_USUARIOS` abre la modal de cualquier evento
- **THEN** `#btnFinalizarEvento` permanece oculto

### Requirement: El calendario de coordinación pinta de verde claro los eventos finalizados
En `pintarEventos()`, para un evento con `REALIZADO = 1` (columna de salida agregada a
`PROC_GET_EVTOS_X_USUARIO`), el evento de FullCalendar SHALL usar `backgroundColor` y `borderColor`
`'#c8e6c9'`, en lugar del color de la agenda (`evento.COLOR`). Un evento con `REALIZADO = 0` o nulo
SHALL seguir pintándose con `evento.COLOR || '#3788d8'`, sin cambios respecto al comportamiento
previo. Este comportamiento aplica únicamente a la vista de coordinación (`PROC_GET_EVTOS_X_USUARIO`);
la vista cliente (`PROC_GET_EVTOS_X_USU_CLIENTE`) no se ve afectada.

#### Scenario: Evento finalizado en la vista de coordinación
- **WHEN** `pintarEventos()` arma el evento de FullCalendar a partir de una fila con `REALIZADO = 1`
- **THEN** `backgroundColor` y `borderColor` del evento son `'#c8e6c9'`

#### Scenario: Evento pendiente en la vista de coordinación
- **WHEN** `pintarEventos()` arma el evento de FullCalendar a partir de una fila con `REALIZADO = 0`
- **THEN** `backgroundColor` y `borderColor` del evento son `evento.COLOR || '#3788d8'`, igual que
  antes de este cambio
