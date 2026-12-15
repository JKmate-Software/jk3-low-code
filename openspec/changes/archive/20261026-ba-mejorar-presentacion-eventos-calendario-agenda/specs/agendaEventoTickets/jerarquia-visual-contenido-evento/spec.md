## Purpose

Define cómo se estructura visualmente el contenido interno (`fc-content`/`fc-event-main`) de cada
evento del calendario de `abm/agendaEventoTickets`, para que el ID, la fecha y el responsable se
distingan entre sí de un vistazo, sin alterar los datos de origen ni los colores de fondo del evento.

## ADDED Requirements

### Requirement: Distribución del contenido del evento en el calendario
El contenido interno de cada evento renderizado por FullCalendar en `abm/agendaEventoTickets`
(`eventos/170421186-FORM_SCRIPTS.js`) SHALL mostrar, dentro del bloque `fc-event-main`, cuatro partes
visualmente diferenciadas en vez de un único nodo de texto plano, en este orden:
- El identificador (`#COD_RECLAMO` o `T#COD_ASIGNACION_JK3`, según corresponda) presentado como badge
  (fondo propio, bordes redondeados) ubicado arriba a la izquierda en pantallas de ancho normal.
- El rango horario del evento (hora de inicio y hora de fin, sin fecha, ej. `10:30 - 11:30`) ubicado
  arriba a la derecha, en la misma fila que el identificador cuando ambos entran; si no entran juntos
  en el mismo renglón, el rango horario baja a su propio renglón debajo del identificador en vez de
  recortarse o forzar overflow horizontal.
- El responsable del evento (nombre de la agenda) en una línea propia, debajo de la fila del
  identificador/rango horario.
- La descripción del evento (nombre del evento) en una línea propia, debajo de la línea del
  responsable.

En pantallas angostas (ancho de viewport 768px o menos), el rango horario SHALL mostrarse primero
(a la izquierda) y el badge del identificador SHALL mostrarse después (a la derecha) dentro de esa
misma fila superior -- orden invertido respecto a pantallas de ancho normal.

#### Scenario: Evento de ticket en pantalla de ancho normal
- **WHEN** el calendario pinta un evento cuyo origen es un ticket (`COD_RECLAMO` no nulo, prefijo
  `#345435` armado por `mapearEventos()`), con horario de 10:30 a 11:30, en un viewport de ancho normal
  (mayor a 768px)
- **THEN** el bloque del evento muestra el badge `#345435` arriba a la izquierda, `10:30 - 11:30` arriba
  a la derecha (o debajo del identificador si no entran juntos), el nombre del responsable en su propia
  línea debajo, y la descripción del evento en una línea propia debajo del responsable

#### Scenario: Evento de tarea en pantalla de ancho normal
- **WHEN** el calendario pinta un evento cuyo origen es una tarea interna (`COD_ASIGNACION_JK3` no
  nulo, prefijo `T#2390` armado por `mapearEventos()`), con horario de 12:00 a 12:30, en un viewport de
  ancho normal (mayor a 768px)
- **THEN** el bloque del evento muestra el badge `T#2390` arriba a la izquierda, `12:00 - 12:30` arriba
  a la derecha (o debajo del identificador si no entran juntos), el nombre del responsable en su propia
  línea debajo, y la descripción del evento en una línea propia debajo del responsable

#### Scenario: Pantalla angosta invierte el orden de la fila superior
- **WHEN** el calendario se ve en un viewport angosto (768px o menos)
- **THEN** el rango horario del evento aparece primero (a la izquierda) y el badge del identificador
  aparece después (a la derecha), en vez del orden de pantallas de ancho normal

#### Scenario: Descripción del evento con el prefijo de ID ya incluido en el dato de origen
- **WHEN** `evento.NOMBRE_EVENTO` ya trae el mismo prefijo de ID concatenado al principio (por
  ejemplo `"T#6127 - Test PW orden kanban 1790173514418"`, producto del texto autocompletado al
  agendar -- ver proposal.md, Why)
- **THEN** la línea de descripción muestra el texto sin ese prefijo duplicado (en el ejemplo,
  `"Test PW orden kanban 1790173514418"`), ya que el ID se pinta aparte en la fila superior

### Requirement: Jerarquía tipográfica del identificador
El identificador (`#COD_RECLAMO` o `T#COD_ASIGNACION_JK3`) SHALL destacarse del resto del contenido
del evento (responsable, fecha, descripción) mediante mayor peso y/o contraste tipográfico, de forma
que sea la primera parte del contenido que se reconoce visualmente.

#### Scenario: Comparación de peso visual dentro del mismo evento
- **WHEN** se renderiza cualquier evento en el calendario
- **THEN** el identificador se distingue del responsable y de la fecha por tener mayor peso/contraste
  tipográfico que ambos

### Requirement: Preservación de datos y estilos existentes
La reestructuración visual del contenido del evento SHALL preservar sin cambios: los datos que trae
`mapearEventos()` y el orden en que los concatena para `title`/`txtEvento`, los colores de
fondo/borde ya definidos por `agendaEventoTickets/color-evento-ticket-finalizado` y
`agendaEventoTickets/pintar-eventos-cliente-ticket`, y el comportamiento de click/edición del evento.

#### Scenario: Evento ya coloreado como finalizado o de otra agenda
- **WHEN** se aplica la nueva jerarquía visual del contenido a un evento que ya tiene un color de
  fondo distinto al default (por ejemplo, gris de ticket finalizado o el color de evento de cliente en
  otra agenda)
- **THEN** el color de fondo/borde del evento no cambia, y el click sobre el evento sigue disparando el
  mismo comportamiento de edición/navegación que antes del cambio
