# agenda_evento_tickets/vista-cliente Specification

## Purpose

Permite que el cliente de un ticket vea, en solo lectura y sin poder elegir otra agenda, los eventos
de los tickets donde él es el cliente.

## Requirements

### Requirement: El cliente no ve ningún selector de agenda
Para un usuario logueado vinculado a `CLIENTES_USUARIOS`, el formulario SHALL ocultar por completo
cualquier panel o control para elegir una agenda.

#### Scenario: Cliente abre el formulario
- **WHEN** un usuario con al menos una fila en `CLIENTES_USUARIOS` abre `abm/agendaEventoTickets`
- **THEN** no se renderiza ningún control para elegir una agenda

### Requirement: Los eventos del cliente se cargan automáticamente
Al cargar, el formulario SHALL resolver los clientes vinculados al usuario logueado
(`PROC_GET_CLIENTES_USUARIO`) y cargar automáticamente los eventos de los tickets
(`RECLAMOS`/`EVENTOS.COD_RECLAMO`) de esos clientes, sin requerir ninguna selección manual.
`PROC_GET_EVTOS_X_USU_CLIENTE` SHALL excluir de ese resultado cualquier evento con
`EVENTOS.INTERNO = 1`.

#### Scenario: Cliente ve sus eventos sin elegir nada
- **WHEN** un usuario vinculado a `CLIENTES_USUARIOS` abre el formulario
- **THEN** el calendario carga automáticamente los eventos de los tickets donde él es el cliente

#### Scenario: Cliente vinculado a más de un COD_CLIENTE
- **WHEN** el usuario logueado tiene más de una fila en `CLIENTES_USUARIOS`
- **THEN** el calendario muestra los eventos de los tickets de todos esos clientes combinados

#### Scenario: Un evento del ticket está marcado como interno
- **WHEN** `PROC_GET_EVTOS_X_USU_CLIENTE` resuelve los eventos de los tickets del cliente logueado y
  alguno de esos eventos tiene `EVENTOS.INTERNO = 1`
- **THEN** ese evento no se incluye en el resultado y por lo tanto no se pinta en el calendario

#### Scenario: Un evento del ticket no está marcado como interno
- **WHEN** `PROC_GET_EVTOS_X_USU_CLIENTE` resuelve los eventos de los tickets del cliente logueado y
  alguno de esos eventos tiene `EVENTOS.INTERNO = 0` (o `NULL`)
- **THEN** ese evento se incluye en el resultado igual que antes

### Requirement: El cliente solo puede ver el detalle del evento, no modificarlo
Al hacer click en un evento, el modal SHALL mostrarse en solo lectura. El cliente no puede crear
eventos nuevos.

#### Scenario: Cliente hace click en un evento
- **WHEN** un usuario en esta vista hace click en un evento de su calendario
- **THEN** el modal se abre mostrando los datos del evento, con todos los campos deshabilitados y sin
  botón de guardar

#### Scenario: Cliente intenta crear un evento nuevo
- **WHEN** un usuario en esta vista intenta seleccionar un rango de fecha/hora en el calendario
- **THEN** no se abre ningún modal de "nuevo evento"
