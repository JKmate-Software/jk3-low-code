## Purpose

Muestra en el calendario y en la modal de evento el ticket (`EVENTOS.COD_RECLAMO`) asociado a un
evento, con un botón de detalle habilitado solo para la vista de coordinación.

## ADDED Requirements

### Requirement: El calendario antepone el número de ticket al título del evento
Para un evento con `EVENTOS.COD_RECLAMO` no nulo, el calendario/grilla SHALL anteponer el número de
ticket al título/texto mostrado del evento, tanto en la vista de coordinación como en la vista
cliente. Un evento sin `COD_RECLAMO` SHALL mostrarse sin ningún prefijo, igual que antes de este
cambio.

#### Scenario: Evento con ticket asociado
- **WHEN** el calendario pinta un evento cuyo `COD_RECLAMO` no es nulo
- **THEN** el título mostrado empieza con el número de ese ticket, seguido del texto del evento

#### Scenario: Evento sin ticket asociado
- **WHEN** el calendario pinta un evento cuyo `COD_RECLAMO` es nulo
- **THEN** el título se muestra igual que antes de este cambio, sin ningún prefijo de ticket

### Requirement: La modal de evento muestra el ticket y su cliente cuando hay ticket asociado
Para un evento con `COD_RECLAMO` no nulo, la modal de alta/edición/vista del evento SHALL mostrar dos
campos de solo lectura: el número de ticket y el cliente de ese ticket (resuelto vía `RECLAMOS`).
Estos campos SHALL mostrarse tanto en la vista de coordinación como en la vista cliente.

#### Scenario: Coordinador abre un evento con ticket asociado
- **WHEN** un usuario `DE_CREAR = 1` abre la modal de un evento cuyo `COD_RECLAMO` no es nulo
- **THEN** la modal muestra, en solo lectura, el número de ese ticket y el cliente asociado

#### Scenario: Cliente abre un evento con ticket asociado
- **WHEN** un usuario vinculado a `CLIENTES_USUARIOS` abre la modal (solo lectura) de un evento cuyo
  `COD_RECLAMO` no es nulo
- **THEN** la modal muestra, en solo lectura, el número de ese ticket y el cliente asociado

### Requirement: La modal de evento oculta los campos de ticket cuando no hay ticket asociado
Para un evento con `COD_RECLAMO` nulo, la modal SHALL ocultar por completo los campos de número de
ticket y cliente.

#### Scenario: Evento sin ticket asociado
- **WHEN** se abre la modal de un evento cuyo `COD_RECLAMO` es nulo
- **THEN** no se muestra ningún campo de número de ticket ni de cliente

### Requirement: El botón "Ver ticket" solo está disponible en la vista de coordinación
Cuando la modal muestra los campos de ticket (`COD_RECLAMO` no nulo), un botón para abrir el detalle
del reclamo SHALL mostrarse únicamente para un usuario `DE_CREAR = 1` (vista de coordinación). Para
un usuario vinculado a `CLIENTES_USUARIOS` (vista cliente), ese botón SHALL no mostrarse.

#### Scenario: Coordinador ve el botón de detalle
- **WHEN** un usuario `DE_CREAR = 1` abre la modal de un evento con `COD_RECLAMO` no nulo
- **THEN** la modal muestra un botón para ver el detalle del reclamo

#### Scenario: Cliente no ve el botón de detalle
- **WHEN** un usuario vinculado a `CLIENTES_USUARIOS` abre la modal de un evento con `COD_RECLAMO` no
  nulo
- **THEN** la modal no muestra ningún botón de detalle del reclamo

#### Scenario: Coordinador hace click en el botón de detalle
- **WHEN** un usuario `DE_CREAR = 1` hace click en el botón de detalle del reclamo
- **THEN** se abre la vista de detalle de ese reclamo, reutilizando la navegación ya existente en el
  ERP hacia un reclamo
