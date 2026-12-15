## Context

Ver `proposal.md` - Why. Estado actual relevante:

- `obtenerEventos(fetchInfo, successCallback, failureCallback)` en
  `eventos/170421186-FORM_SCRIPTS.js` es la fuente de eventos de FullCalendar (`events` como
  función). Rama `else` (operador, no `_es_cliente`): si no hay `window._cod_agenda_seleccionada`
  devuelve `[]`; si hay, llama a `PROC_GET_EVTOS_X_USUARIO(PCOD_USUARIO, PCOD_AGENDA, FECHA_DESDE,
  FECHA_HASTA)` y mapea el resultado con `mapearEventos()`.
- `mapearEventos(dtsevento)` arma los objetos de FullCalendar (`id`, `title`, `start`, `end`,
  `backgroundColor`/`borderColor`, `extendedProps`) y decide el color según `REALIZADO`,
  `TICKET_FINALIZADO` y `COD_ASIGNACION_JK3` (ver spec `color-evento-ticket-finalizado` y
  `soporte-eventos-tarea`).
- `codReclamo` (querystring `nroTicket`) ya se lee al tope de la IIFE. El handler que llama a
  `PROC_GET_INFO_TICKET_PORTAL(P_COD_RECLAMO: codReclamo)` (dentro del bloque que resuelve
  `codUsuarioResponsableTicket`) recibe `COD_CLIENTE_TICKET` en `resultados[0]` pero hoy no lo
  guarda en ninguna variable de módulo -- se descarta.
- `EVENTOS.COD_CLIENTE` (FK a `CLIENTES`) ya existe en la tabla; no hace falta ALTER TABLE.
- Patrón de SP gemelo: `PROC_GET_EVTOS_X_USUARIO(PCOD_USUARIO INTEGER, PCOD_AGENDA INTEGER,
  FECHA_DESDE DATE, FECHA_HASTA DATE)`, `SELECT ... FOR ... SUSPEND`, sin contrato
  `RESULTADO`/`MENSAJE_ERROR` (es un `DATASET_SQL` de solo lectura, como todos sus pares ya
  linkeados en `dependencias.json`).

## Goals / Non-Goals

**Goals:**
- Traer y pintar los eventos del cliente del ticket sin tocar el camino existente de eventos del
  responsable (mismo contrato de `PROC_GET_EVTOS_X_USUARIO`, misma firma, sin cambios).
- Resolver de forma determinística el caso de un evento que aparece en ambas fuentes (mismo
  `COD_EVENTO` devuelto por `PROC_GET_EVTOS_X_USUARIO` y por `PROC_GET_EVTOS_X_CLIENTE`).

**Non-Goals:**
- No se toca la rama `_es_cliente` (vista del cliente logueado sobre su propia agenda vía
  `PROC_GET_EVTOS_X_USU_CLIENTE`) -- es un concepto distinto (rol de quien mira la pantalla, no el
  cliente del ticket que se está agendando).
- No se bloquea ni valida superposición de horario -- es solo indicación visual (ver proposal.md -
  Fuera de alcance de la tarea).
- No se cambia el color/lógica ya definida para `REALIZADO`, `TICKET_FINALIZADO` ni
  `COD_ASIGNACION_JK3`.

## Decisions

### Nuevo procedure `PROC_GET_EVTOS_X_CLIENTE`, no extender `PROC_GET_EVTOS_X_USUARIO`

Se crea un procedure nuevo en vez de agregar un parámetro opcional a `PROC_GET_EVTOS_X_USUARIO`,
porque el filtro real es distinto (`EVENTOS.COD_CLIENTE` vs. `EVENTOS.COD_USUARIO_CREADOR`, sin
join a agenda del usuario) y mezclar ambos casos en un único SP con parámetros opcionales
complejiza el `WHERE` y arriesga una regresión en el camino ya probado del responsable.
`PROC_GET_EVTOS_X_CLIENTE` reutiliza el mismo patrón de columnas de salida que
`PROC_GET_EVTOS_X_USUARIO` (`COD_AGENDA, AGENDA, COD_EVENTO, NOMBRE_EVENTO, COD_SERVICIO_SEPELIO,
FECHA_HORA_INICIO, FECHA_HORA_FIN, COLOR, TICKET_FINALIZADO, COD_ASIGNACION_JK3`) para poder
reutilizar `mapearEventos()` del lado JS sin reescribirlo.

Firma: `PROC_GET_EVTOS_X_CLIENTE(PCOD_CLIENTE INTEGER, FECHA_DESDE DATE, FECHA_HASTA DATE)`. Se
sigue la convención de nombre de parámetro ya usada por su gemelo (`PCOD_USUARIO`, sin guion bajo
tras `P`) en vez del prefijo genérico `P_` de `firebird-conventions`, para mantener consistencia
dentro de esta misma familia de SPs de agenda ya linkeados (`PROC_GET_EVTOS_X_USUARIO`,
`PROC_GET_EVTOS_X_USU_CLIENTE`). Sin contrato `RESULTADO`/`MENSAJE_ERROR`: es un `SELECT` de
lectura con `SUSPEND`, igual que sus pares.

### Guardar `COD_CLIENTE_TICKET` en una variable de módulo nueva

Se agrega `var _codClienteTicket = null;` junto a las demás variables de módulo de la IIFE, y se
asigna dentro del callback existente de `PROC_GET_INFO_TICKET_PORTAL`
(`_codClienteTicket = resultados[0].COD_CLIENTE_TICKET || null;`) sin tocar el resto de ese
callback (sigue resolviendo `asuntoTicket`/`descripcionTicket`/`codUsuarioResponsableTicket` igual
que hoy).

### Merge y dedupe en `obtenerEventos()`, no en SQL

El filtrado por `COD_CLIENTE` y por `COD_USUARIO_CREADOR` se mantiene en dos llamadas
independientes (una por cada SP) en vez de un único `UNION` en el SP nuevo, porque cada llamada
depende de un dato distinto disponible en JS en momentos distintos (`PCOD_AGENDA`/
`PCOD_USUARIO` seleccionados en el panel vs. `_codClienteTicket` resuelto al cargar el ticket) y
porque mantener el camino del responsable sin tocar reduce el riesgo de regresión (ver Goals).

`obtenerEventos()` dispara ambas llamadas en paralelo cuando `_codClienteTicket` tiene valor (vía
`WebserviceJKMT.Ejecutar` x2 + un contador de pendientes, mismo patrón ya usado en
`FORM_ONLOAD.js` con `_origenesPendientes`/`marcarOrigenResuelto` para sincronizar dos llamadas
asíncronas). Si `_codClienteTicket` es `null` (sin ticket, o ticket sin cliente resuelto), se omite
la segunda llamada y el comportamiento es idéntico al actual.

Dedupe: se arma primero la lista de eventos del cliente (vía `mapearEventos` con un flag
`esEventoCliente: true` que fuerza el color distintivo), y luego la lista del responsable
filtrando por `COD_EVENTO` fuera de un `Set` de los IDs ya traídos por el cliente -- un evento que
aparece en ambas respuestas se pinta una sola vez, con el color de "evento del cliente" (es la
lectura que más le importa al operador en este flujo: "este cliente ya tiene algo acá", más allá de
quién lo creó).

### Color distintivo: azul-cian `#17a2b8` (Bootstrap `info`)

No colisiona con `#3788d8` (default/responsable), `#c8e6c9` (realizado), `#6c757d` (ticket
finalizado) ni `#7e57c2` (evento de tarea). Se aplica con la misma precedencia que ya usa
`mapearEventos()` (realizado > ticket finalizado > resto), insertada antes de la rama
`COD_ASIGNACION_JK3` para que un evento de tarea del cliente igual se distinga como "del cliente"
primero -- no hay combinación de tarea + cliente del ticket esperada en los criterios de
aceptación, así que cualquier precedencia razonable sirve; se deja documentado por si aparece ese
caso en QA.

**Ajuste pedido por el desarrollador tras probar en vivo**: el color de cliente NO se aplica a todo
el lote devuelto por `PROC_GET_EVTOS_X_CLIENTE` -- se evalúa evento por evento comparando
`evento.COD_AGENDA` contra `window._cod_agenda_seleccionada` (la agenda activa en #panelAgendas). Un
evento del cliente que pertenece a la agenda actualmente seleccionada se pinta igual que un evento
propio (azul default): el operador está viendo su propia agenda, no tiene sentido remarcarle como
"del cliente" algo que él mismo está agendando ahí. Solo se distingue con el color de cliente cuando
`COD_AGENDA` pertenece a OTRA agenda. Como `obtenerEventos()` se vuelve a llamar en cada cambio de
fila de #panelAgendas (mismo mecanismo ya usado por `cargarEventos()`), el color de un mismo evento
cambia dinámicamente: azul mientras está seleccionada su propia agenda, cian apenas se selecciona
otra -- sin tocar el dato en BD. `mapearEventos()` acepta el segundo parámetro como booleano fijo
(responsable, siempre `false`) o como función `(evento) => boolean` (cliente, evaluada por evento).

### Gap descubierto durante la implementación: `PROC_GRABAR_EVENTO` nunca persiste `EVENTOS.COD_CLIENTE`

Verificado en vivo con el ticket real #74818 (cliente JARDINES DE PAZ S.A., `COD_CLIENTE_TICKET`
501858): `PROC_GET_EVTOS_X_CLIENTE` funciona correctamente contra datos ya existentes, pero un evento
agendado nuevo desde un ticket (ej. ticket #74816, mismo cliente) no aparece después al abrir otro
ticket de ese cliente. Causa raíz confirmada en el DDL de `PROC_GRABAR_EVENTO`: el procedure sí
resuelve `V_COD_CLIENTE` (`SELECT R.COD_CLIENTE FROM RECLAMOS R WHERE R.COD_RECLAMO = :COD_RECLAMO`)
para validar la macro `TICKAGEND`/armar el mensaje del cliente, pero el `INSERT INTO EVENTOS` nunca
incluye la columna `COD_CLIENTE` -- queda NULL en todo evento creado desde este formulario,
independientemente de si tiene `COD_RECLAMO`. No hay trigger sobre `EVENTOS` que la complete después
(`get_dependencies` sobre `EVENTOS` solo muestra triggers que tocan `COD_EVENTO`, ninguno
`COD_CLIENTE`). Esto no estaba contemplado en el alcance original (se asumió que la columna ya se
poblaba en algún punto del flujo existente).

**Fix**: `PROC_GRABAR_EVENTO` agrega `COD_CLIENTE` a la lista de columnas/valores del `INSERT INTO
EVENTOS`, usando el `V_COD_CLIENTE` que el procedure ya resuelve (NULL cuando `COD_RECLAMO` es NULL,
igual que hoy para un alta libre). `PROC_MODIFICAR_EVENTO` no se toca: no recibe `COD_RECLAMO` como
parámetro y no permite re-asociar un evento a otro ticket, así que `COD_CLIENTE` queda fijo desde la
creación.

## Risks / Trade-offs

- [`PROC_GET_EVTOS_X_CLIENTE` sin índice por `COD_CLIENTE` en `EVENTOS` podría ser lento en una
  tabla grande] → Mitigation: revisar con `get_indices`/`get_dependencies` antes de aplicar el
  script si la tabla tiene volumen relevante; si no hay índice sobre `COD_CLIENTE`, agregarlo en el
  mismo script (ver tasks.md).
- [Dos llamadas asíncronas en paralelo por cada refetch del calendario (cambio de mes/semana)
  duplica la carga de red respecto de hoy] → Mitigation: ambas comparten el mismo rango de fechas ya
  calculado, y el segundo llamado solo se dispara cuando hay ticket con cliente resuelto (no en el
  alta libre de eventos) -- impacto acotado a este flujo puntual.

## Open Questions

(ninguna -- el criterio de dedupe y el color quedaron resueltos arriba; no se detectó ambigüedad de
alcance adicional al revisar `AGENTS.md`, `dependencias.json` ni las specs ya archivadas del
formulario)
