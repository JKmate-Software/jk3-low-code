## Context

Ver `proposal.md` - Why. Tres formularios independientes (`abm/misTareas`, `abm/detalleTicket`,
`abm/detalleTicketInterno`) cada uno con su propio JS de eventos aislado (JK3 no comparte módulos
JS entre formularios): no existe un mecanismo de "componente compartido" real, solo copiar/clonar
markup + JS de un formulario a otro, tal como ya se hizo antes con el avatar de
`dashboardTicketsInterno` (`getIniciales`/`COLOR_PERFIL_JK`) y con el de "Otras tareas del ticket"
en `misTareas` (que ya usa ese mismo patrón de avatar, ver
`eventos/170421183-FORM_SCRIPTS.js:465`).

El panel de agenda de referencia (`card-agenda` en `abm/detalleTicketInterno`) consume su origen de
datos mediante la función `recargarInformacionAgenda()` (no incluida en el grep de este documento;
se investiga su webservice/procedure exacto al implementar) y renderiza con
`cargarInformacionAgenda(datos)`. El indicador que hoy antecede a cada persona es el badge
`badge-counter`/`badge-counter-verde` (rojo si el evento está vencido, verde si no), no un
indicador de disponibilidad de la persona - el cambio de este change reemplaza ESE badge por el
avatar, no agrega un concepto nuevo de "disponibilidad".

## Goals / Non-Goals

**Goals:**
- Un único patrón visual de panel lateral ("card-header-columna-derecha" + icono + contador) para
  "Otras tareas del ticket" y los tres "Agenda / planificación".
- Un único patrón de avatar (`getIniciales` + `COLOR_PERFIL_JK`, fondo `#3B82F6` por defecto) para
  identificar personas en los tres paneles de agenda.
- Filtrado por `COD_ASIGNACION_JK3` resuelto en el origen de datos (parámetro de la llamada al
  webservice/procedure que alimenta la agenda), no en el cliente, para no traer registros de más.

**Non-Goals:**
- No se unifica el código JS entre formularios en un archivo/librería compartida: cada formulario
  JK3 mantiene su propia copia del componente, como ya es el patrón establecido en este repo.
- No se cambia el mecanismo de creación/edición de agendas (`agendaEventoTickets`), solo cómo se
  listan en estos paneles laterales.
- No se toca el modal completo de agenda (`abrirModalAgenda` / iframe a `agendaEventoTickets`) más
  allá de lo que ya dispara `cargarInformacionAgenda`.

## Decisions

- **Filtrado por `COD_ASIGNACION_JK3` en el webservice, con parámetro explícito**: en vez de pedir
  siempre "todas las agendas del ticket" y filtrar en JS, se ajusta (o se agrega un parámetro a) el
  webservice/procedure que alimenta `cargarInformacionAgenda` para que cada formulario pida
  exactamente el subconjunto que necesita (`detalleTicket`: `COD_ASIGNACION_JK3 IS NULL`;
  `misTareas`: `COD_ASIGNACION_JK3 = :COD_ASIGNACION` de la tarea abierta). Alternativa descartada:
  filtrar en el cliente trayendo todas las agendas del ticket - se descarta porque expondría al
  cliente (en `detalleTicket`) información de agendas internas ligadas a tareas JK3 antes de
  filtrarlas, lo cual es justamente lo que la propuesta busca evitar.
- **Reutilizar `getIniciales`/patrón de color tal cual existe en `misTareas` y
  `dashboardTicketsInterno`**, no reinventar un cálculo de iniciales nuevo. Cada formulario ya
  tiene o necesita su propia copia de `getIniciales` en su `FORM_SCRIPTS.js` (JK3 no comparte
  funciones entre formularios), así que se clona la implementación ya validada en
  `dashboardTicketsInterno`/`misTareas` en los formularios que todavía no la tengan.
- **Clonar el panel de agenda desde `detalleTicketInterno` hacia `detalleTicket` y `misTareas`**
  en vez de diseñar un layout nuevo, para minimizar divergencia visual entre los tres paneles y
  reducir el trabajo de QA (mismo markup, mismas clases CSS, solo cambia el origen de datos y el
  filtro).

## Risks / Trade-offs

- [Tres copias del mismo componente de agenda en tres formularios] → un bug encontrado después en
  uno de ellos no se corrige automáticamente en los otros dos; mitigación: dejar en `tasks.md` una
  tarea explícita de verificar visualmente los tres paneles lado a lado antes de dar el change por
  terminado.
- [El webservice/procedure real detrás de `recargarInformacionAgenda()` no fue identificado en esta
  etapa de planificación] → si agregar el filtro por `COD_ASIGNACION_JK3` implica modificar la
  firma de un procedure ya usado por otros formularios/webservices, corresponde correr
  `JKMT_DONDE_SE_USA` sobre ese procedure al implementar (no se pudo hacer en esta propuesta por no
  tener aún el nombre exacto del objeto) y tratarlo como riesgo ALTO si agrega/quita parámetros.
- [`dashboardDesarrollo` tiene su propia implementación de avatar+iniciales, distinta a la de
  `dashboardTicketsInterno`] → se descartó como referencia porque el brief de la tarea nombra
  explícitamente `dashboardTicketsInterno`, que además tiene spec propio
  (`dashboardTicketsInterno/avatar-iniciales-pendientes-responsable`) documentando el patrón exacto
  a replicar; si el desarrollador confirma que `dashboardDesarrollo` es la referencia correcta, hay
  que actualizar las specs de este change antes de implementar.

## Open Questions

- Nombre exacto del webservice/procedure que alimenta `recargarInformacionAgenda()` en
  `detalleTicketInterno`, necesario para decidir si el filtro por `COD_ASIGNACION_JK3` se agrega
  como parámetro nuevo o ya existe sin usar. No cambia el approach ni las specs, se resuelve al
  implementar.
