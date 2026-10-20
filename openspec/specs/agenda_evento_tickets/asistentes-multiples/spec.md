# agenda_evento_tickets/asistentes-multiples Specification

## Purpose

Permite coordinar un evento entre varios usuarios (agenda principal + hasta dos asistentes),
validando disponibilidad de cada uno antes de grabar, y que el evento le aparezca en el calendario
propio de cada asistente, no solo en el del coordinador.

## Requirements

### Requirement: El modal de evento admite hasta dos asistentes además de la agenda principal
El modal de "nuevo evento"/"editar evento" (vista de coordinación) SHALL permitir agregar, además de
la agenda principal, una cantidad variable de agendas asistentes adicionales (una fila de selección
por asistente, agregable con un botón "Agregar asistente" y quitable de a una), sin un tope numérico
fijo bajo.

#### Scenario: Coordinador agrega varios asistentes a un evento nuevo
- **WHEN** el usuario completa el modal de nuevo evento con la agenda principal y agrega N agendas
  asistentes adicionales (N puede ser mayor a 2), y guarda
- **THEN** se crea la fila principal en `EVENTOS` (con la agenda principal) más una fila-copia en
  `EVENTOS` por cada uno de los N asistentes (con `COD_AGENDA` = la suya propia y
  `COD_EVENTO_PRINCIPAL` apuntando a la fila principal), y las N+1 quedan linkeadas en
  `EVENTOS_USUARIOS` (cada una con su propio `COD_EVENTO` y su propio `COD_USUARIO`)

#### Scenario: Al editar, se precargan todos los asistentes vigentes sin tope
- **WHEN** el usuario abre para editar un evento existente que tiene más de 2 asistentes vigentes
- **THEN** el modal agrega una fila de asistente por cada registro devuelto por
  `PROC_GET_EVENTO_ASISTENTES`, sin limitarse a los primeros 2

#### Scenario: Guardar un evento sin ningún asistente sigue funcionando
- **WHEN** el usuario completa el modal solo con la agenda principal, sin agregar ninguna fila de
  asistente, y guarda
- **THEN** el evento se graba únicamente con la agenda principal, igual que antes de este cambio

### Requirement: Se valida disponibilidad de cada agenda antes de grabar
Antes de grabar o modificar un evento, el formulario SHALL validar la disponibilidad de la agenda
principal y de cada asistente seleccionado, en una sola llamada a
`PROC_CHECK_DISPONIB_AGENDAS` (nunca una llamada por agenda), que respeta
`AGENDA_EVENTOS.ADMITE_HORARIOS_SUPERPUESTOS`. Si alguna agenda no está disponible, el
formulario SHALL impedir el guardado y SHALL indicar cuál agenda está ocupada.

#### Scenario: Un asistente ya tiene un evento en ese horario
- **WHEN** el usuario intenta guardar un evento donde una de las agendas asistentes ya tiene otro
  evento superpuesto en el mismo horario, y esa agenda no admite horarios superpuestos
- **THEN** el evento no se graba, ninguna fila se inserta en `EVENTOS`/`EVENTOS_USUARIOS`, y se le
  informa al usuario qué agenda está ocupada

#### Scenario: Todas las agendas están libres
- **WHEN** el usuario intenta guardar un evento y la agenda principal y todos los asistentes
  seleccionados están disponibles en ese horario
- **THEN** el evento se graba normalmente: la fila principal en `EVENTOS`, una fila-copia por cada
  asistente, y una fila en `EVENTOS_USUARIOS` por cada agenda involucrada

#### Scenario: Editar un evento existente no lo cuenta contra sí mismo
- **WHEN** el usuario edita un evento existente sin cambiar el horario de una de sus agendas ya
  asociadas
- **THEN** la validación de disponibilidad de esa agenda no lo rechaza por superponerse con el propio
  evento que se está editando

### Requirement: El evento aparece en el calendario propio de cada asistente
Cada asistente SHALL poder ver el evento coordinado al abrir su propio calendario (en el formulario
`agendaEvento`, su agenda personal habitual), porque cuenta con su propia fila de `EVENTOS` en su
propia agenda.

#### Scenario: Un asistente abre su propio calendario
- **WHEN** un asistente agregado a un evento coordinado desde `agendaEventoTickets` abre su calendario
  personal
- **THEN** el evento aparece con los mismos datos (título, descripción, horario) que ve el
  coordinador en la fila principal

### Requirement: Editar un evento existente actualiza sus asistentes
El formulario SHALL poder guardar la edición de un evento existente, reflejando los cambios en la
lista de asistentes (altas y bajas) tanto en `EVENTOS_USUARIOS` como en las filas-copia de `EVENTOS`
de cada asistente.

#### Scenario: Editar un evento cambiando sus asistentes
- **WHEN** el usuario edita un evento existente, saca un asistente y agrega otro distinto, y guarda
- **THEN** el guardado se completa sin error; la fila-copia del asistente quitado se elimina, se crea
  una fila-copia nueva para el asistente agregado, y `EVENTOS_USUARIOS` refleja exactamente la
  agenda principal más los asistentes vigentes

#### Scenario: Editar un evento sin tocar asistentes
- **WHEN** el usuario edita solo el título o la descripción de un evento existente, sin cambiar sus
  agendas asociadas
- **THEN** el guardado se completa sin error, las filas-copia se regeneran con los datos
  actualizados, y la lista de asistentes en `EVENTOS_USUARIOS` queda igual que antes
