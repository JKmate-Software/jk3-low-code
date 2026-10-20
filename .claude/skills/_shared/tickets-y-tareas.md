# Tickets y tareas JKmate (referencia compartida de los skills jkmate-*)

No es un skill: lo leen `jkmate-explore`, `jkmate-propose`, `jkmate-client-validate`, `jkmate-client-quote`,
`jkmate-archive` y `jkmate-update` cuando necesitan traer, citar o actualizar un ticket o una tarea.

## MCP

Las tools están en el MCP de tickets conectado: `tickets-jkmate-mcp` o `mcp-tickets-jakemate`, con
prefijo variable según la instalación (p. ej. `mcp__claude_ai_tickets-jkmate-mcp__*`). Cargalas con
ToolSearch si están diferidas y revisá su firma antes de llamarlas. Si el MCP no está conectado o pide
autorización, decíselo al usuario y seguí sin bloquear: queda como pendiente manual.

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
Busca solo entre las tareas de un desarrollador (por defecto, el autenticado): si no sabés de quién es,
preguntá el `COD_DESARROLLADOR` (o el nombre, y resolvelo con `listar_desarrolladores`) en vez de
asumir "mis tareas". Pasá un rango amplio en `FECHA_INICIO_D`/`FECHA_INICIO_H` e `IN_TERMINADAS: true`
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
valor exacto que se va a mandar. Son visibles para otras personas y no se deshacen.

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
