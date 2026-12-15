## MODIFIED Requirements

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
