# avatar-iniciales-panel-agenda Specification

## Purpose

Da identidad visual legible a cada persona agendada en el panel "Agenda / planificación" de
`abm/detalleTicketInterno`, mostrando sus iniciales sobre su color de perfil en vez del badge de
color rojo/verde que hoy solo indica si el evento está vencido.

## Requirements

### Requirement: Avatar circular con iniciales por persona agendada
En `abm/detalleTicketInterno`, la función `cargarInformacionAgenda(datos)` (evento
`eventos/170421176-FORM_SCRIPTS.js`) SHALL renderizar, para cada fila de `#agenda-lista`, un avatar
circular con las iniciales de `agenda.USUARIO_AGENDA` en texto blanco y negrita sobre fondo
`agenda.COLOR_PERFIL_JK` (o `#3B82F6` si es nulo/vacío), en reemplazo del badge
`badge-counter`/`badge-counter-verde` que hoy antecede al nombre de la persona.

#### Scenario: Persona con nombre y color de perfil definidos
- **WHEN** `cargarInformacionAgenda(datos)` procesa un `item` con `USUARIO_AGENDA = "Juan Perez"` y
  `COLOR_PERFIL_JK = "#FF5722"`
- **THEN** la fila muestra un avatar circular con fondo `#FF5722` y las iniciales `"JP"` en texto
  blanco y negrita, en vez del badge de color por vencimiento

#### Scenario: Persona sin color de perfil definido
- **WHEN** `cargarInformacionAgenda(datos)` procesa un `item` con `COLOR_PERFIL_JK` nulo o vacío
- **THEN** el avatar circular usa `#3B82F6` como color de fondo

#### Scenario: Vencimiento del evento sigue indicado por el texto de fecha
- **WHEN** la `FECHA_HASTA` de una agenda ya pasó
- **THEN** la fila conserva la indicación de vencido en el texto de fecha (`text-danger`), aunque el
  avatar de la persona ya no cambie de color según ese estado
