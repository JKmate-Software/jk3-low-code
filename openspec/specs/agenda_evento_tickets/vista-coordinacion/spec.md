# agenda_evento_tickets/vista-coordinacion Specification

## Purpose

Permite a personal `DE_CREAR` coordinar/agendar tickets, viendo y eligiendo entre agendas de otros
usuarios `DE_CREAR`, con su propia agenda preseleccionada por comodidad al entrar.

## Requirements

### Requirement: El selector de agenda lista solo usuarios DE_CREAR
Para un usuario logueado que no está vinculado a `CLIENTES_USUARIOS`, el panel de selección de
agenda y el combo del modal de evento SHALL listar únicamente agendas (`AGENDA_EVENTOS`) cuyo
`COD_USUARIO` corresponde a un `USUARIOS.DE_CREAR = 1`.

#### Scenario: Coordinador abre el formulario
- **WHEN** un usuario con `DE_CREAR = 1` (sin filas en `CLIENTES_USUARIOS`) abre
  `abm/agendaEventoTickets`
- **THEN** el panel de selección de agenda y el combo del modal solo muestran agendas cuyo dueño
  tiene `DE_CREAR = 1`; ninguna agenda de un usuario con `DE_CREAR = 0` o NULL aparece

### Requirement: La agenda propia se preselecciona automáticamente, sin restringir la elección
Al cargar el formulario, si el usuario logueado tiene una agenda propia en la lista de agendas
`DE_CREAR`, el formulario SHALL preseleccionarla automáticamente. El usuario SHALL poder elegir
cualquier otra agenda `DE_CREAR` de la lista sin ninguna restricción.

#### Scenario: Usuario abre el formulario y ve su propia agenda ya seleccionada
- **WHEN** un usuario `DE_CREAR = 1` con agenda propia (`USUARIOS.COD_AGENDA_EVENTO`) abre el
  formulario
- **THEN** su propia agenda aparece ya seleccionada en el panel, sin que tenga que elegirla

#### Scenario: Usuario cambia a la agenda de un colega
- **WHEN** el mismo usuario, con su agenda ya preseleccionada, elige otra agenda `DE_CREAR` de la
  lista
- **THEN** el formulario permite el cambio sin restricción y muestra los eventos de esa otra agenda

### Requirement: El coordinador puede crear y editar eventos con normalidad
Un usuario en esta vista SHALL poder crear eventos nuevos y editar eventos existentes, sin ninguna
restricción de solo lectura.

#### Scenario: Coordinador crea un evento nuevo
- **WHEN** un usuario `DE_CREAR = 1` completa y guarda el modal de nuevo evento
- **THEN** el evento se graba con normalidad

#### Scenario: Coordinador edita un evento existente
- **WHEN** un usuario `DE_CREAR = 1` edita un evento existente y guarda
- **THEN** la edición se completa sin error
