# Tickets y tareas JKmate (referencia compartida de los skills jkmate-*)

No es un skill: lo leen `jkmate-explore`, `jkmate-propose`, `jkmate-client-validate`, `jkmate-client-quote`,
`jkmate-archive` y `jkmate-update` cuando necesitan traer, citar o actualizar un ticket o una tarea.

## MCP

Las tools están en el MCP de tickets `tickets-jkmate-mcp` (conector de claude.ai, tools
`mcp__claude_ai_tickets-jkmate-mcp__*`). Cargalas con
ToolSearch si están diferidas y revisá su firma antes de llamarlas. Si el MCP no está conectado o pide
autorización, decíselo al usuario y seguí sin bloquear: queda como pendiente manual.

## Quién es "yo"

El conector identifica al dueño de la cuenta de Claude (token OAuth guardado por cuenta, no por
equipo), que puede no ser quien está trabajando si la cuenta se comparte. Por eso, cuando el pedido
habla del propio desarrollador ("creame una tarea a mí", "mis tareas", "asignámela"):

- Usá `JKMATE_COD_DESARROLLADOR` de `.env` (raíz del repo) y pasalo **siempre explícito**:
  `COD_DESARROLLADOR` en `crear_tarea`/`editar_tarea`, `IN_COD_DESARROLLADOR` en
  `listar_tareas_desarrollador`, `COD_DESARROLLADOR` en `listar_tareas_responsable`.
- Nunca lo resuelvas omitiendo el parámetro ni con `user_info`. Si la variable falta o está vacía,
  preguntá el código (o el nombre, y resolvelo con `listar_desarrolladores`) y sugerí cargarlo en
  `.env`.
- `listar_tickets` ("mis tickets") y `agenda_usuario` ("mi agenda") no reciben usuario: siempre
  devuelven los del dueño del token. Si `JKMATE_COD_DESARROLLADOR` no coincide con el
  `codDesarrollador` de `user_info`, avisá que el resultado es del dueño de la cuenta, no del
  desarrollador del `.env`.

## Traer un ticket

Con el número (`COD_RECLAMO` / `NRO_TICKET`), llamá en paralelo:

- `detalle_ticket` (`P_COD_RECLAMO`): estado, prioridad, tipo, asignado, cliente, título, tipo de
  sistema, contacto, fechas.
- `historial_ticket` (`P_COD_RECLAMO`, `P_SOLO_VISIBLE_CLIENTE: false`): mensajes y eventos en orden
  cronológico, incluidas notas internas. La descripción real del problema casi siempre está en el
  primer mensaje: no la saltees.

Si `detalle_ticket` dice que no existe o da error, avisá y no sigas como si hubiera ticket. Si el
historial viene vacío, seguí con el detalle y avisá que no hay mensajes.

Brief (listá solo los campos que vinieron, sin inventar):

```markdown
## Ticket #<numero> -- <titulo>

**Estado:** ... | **Prioridad:** ... | **Cliente:** ... | **Tipo de sistema:** ...
**Asignado a:** ... | **Creado:** ... | **Último cambio:** ...

### Historial (cronológico)
- [<fecha>] <autor/evento>: <mensaje o cambio de estado>
```

## Traer una tarea

Con el número (`COD_ASIGNACION_JK3`), usá `listar_tareas_desarrollador` con `IN_COD_ASIGNACION_JK3`.
Busca solo entre las tareas de un desarrollador (si se omite, el del token, que puede no ser el
correcto; ver "Quién es yo"): pasá `IN_COD_DESARROLLADOR` explícito. Si no sabés de quién es,
preguntá el `COD_DESARROLLADOR` (o el nombre, y resolvelo con `listar_desarrolladores`); si es del
propio desarrollador, usá `JKMATE_COD_DESARROLLADOR`. Pasá un rango amplio en `FECHA_INICIO_D`/`FECHA_INICIO_H` e `IN_TERMINADAS: true`
para no perderla por filtros.

Su `DESCRIPCION` (estructura de `crear-tarea-dev`: Resumen, Análisis, Objetivos, Fuera de alcance,
Mockup, Criterios de aceptación, Especificaciones técnicas, Referencias) sirve de brief. Si trae
`NRO_TICKET`, guardalo también.

## Trazabilidad en proposal.md

`jkmate-propose` deja como primeras líneas de `proposal.md` (antes del primer encabezado) solo las que
tengan número:

```
**Tarea JKmate:** #<numero_tarea> -- <nombre de la tarea>
**Ticket JKmate:** #<numero_ticket> -- <título breve del ticket>

```

Los demás skills las leen de ahí. Si no están, el change no tiene tarea ni ticket: no es un error ni
algo para preguntar.

## Acciones sobre tareas y tickets

Siempre con confirmación explícita del usuario para esa acción puntual, mostrándole antes el texto o
valor exacto que se va a mandar. Son visibles para otras personas y no se deshacen. Única excepción:
el comentario de tarea de "Mensajes de inicio y cierre" (abajo).

- **Comentar una tarea:** `agregar_comentario_tarea` (`COD_ASIGNACION_JK3`, `MENSAJE`).
- **Editar una tarea:** `editar_tarea` (requiere `COD_ASIGNACION_JK3`, `NOMBRE`, `COD_DESARROLLADOR`).
  Traé antes la tarea con `listar_tareas_desarrollador` y partí de sus valores actuales: nunca mandes
  campos vacíos que pisen los existentes. No tiene campo de estado: marcar una tarea como terminada es
  una acción manual.
- **Comentar un ticket / cambiarle el estado:** `agregar_mensaje_ticket` (`P_COD_RECLAMO`), con
  `P_MENSAJE` (preguntá si va como nota interna, `P_ES_INTERNO: true`, o visible para el cliente) y/o
  `P_NUEVO_COD_RESULTADO_RECLAMO` (resolvé el código con `listar_resultados_reclamo`, no lo asumas).
  Cambiar el estado solo lo permite un usuario operador: si lo rechaza, informalo sin reintentar.

Al informar, sé preciso sobre la acción real: "comentada" no es "editada" ni "cerrada".

## Mensajes de inicio y cierre (`jkmate-propose` / `jkmate-archive`)

Excepción acotada a la regla de confirmación de arriba: solo para estos dos mensajes, que los skills
dejan siempre que el change tenga tarea y/o ticket (cada uno con lo que tenga; sin ninguno, no
aplica).

| | Ticket (cliente) | Tarea (equipo) |
|---|---|---|
| Tool | `agregar_mensaje_ticket` con `P_ES_INTERNO: false` (visible para el cliente) | `agregar_comentario_tarea` |
| Tono | Llano, sin jerga técnica: nada de nombres de SP, tablas, webservices, eventos, changes ni OpenSpec. Se habla del formulario o proceso como lo ve el cliente (ej. "Imputación y facturación"). | Técnico: change, formularios, objetos de BD, scripts, decisiones. |
| Confirmación | Mostrale al desarrollador el texto exacto y pedí ok. Si sugiere un ajuste, reescribilo, mostralo de nuevo y volvé a pedir ok. Solo se publica con ok sobre la última versión; si declina, no se publica. | Se guarda **sin preguntar**. Informá en el Resultado que se comentó (o el error). |

**Inicio (`jkmate-propose`)**
- Ticket: una o dos oraciones que digan que se inicia el desarrollo y qué se va a hacer, a muy alto
  nivel. Ej.: "Se inicia el desarrollo para corregir el cálculo de interés en el proceso de
  Imputación y facturación."
- Tarea: change creado (`<name>`), enfoque técnico en pocas líneas (objetivo, formularios y objetos
  tocados, scripts en `pendientes/`, riesgos de `JKMT_DONDE_SE_USA` si los hubo) y ruta
  `openspec/changes/<name>/`.

**Cierre (`jkmate-archive`)**
- Ticket: qué se hizo, en lenguaje del cliente, y en una o dos oraciones cómo se usa o qué cambia
  para el usuario (dónde está). Extensión **entre 500 y 600 caracteres aprox.**: contalos antes de
  mostrarlo y recortá si se pasa (priorizá qué se hizo y qué cambia; sin detalle paso a paso). No
  prometas fechas de pase a producción ni nada que el change no haga.
- Tarea: resumen técnico de lo implementado (objetos de BD creados/modificados, controles y eventos
  tocados, scripts aplicados, migración subida con su `codScript` si la hubo), carpeta del archive y
  pendientes manuales que queden (scripts sin aplicar, marcar la tarea como terminada).

Si el MCP no está disponible o la llamada falla, no reintentes: informalo y dejá el texto en el
Resultado para cargarlo a mano.
