## Context

Ver `proposal.md` - Why. `GRID_NOTIFICACIONES` (formulario `notificaciones`, ID `170771189`) es una
grilla DataTables estándar de JK3. El patrón de referencia (`mostrarMensajeVacio()`,
`JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, líneas ~1136-1161 y su uso en
`GRID_MISTICKETS`/`GRID_MISFACTURAS`, líneas ~1192-1202) ya resuelve el timing (wrapper
`.dataTables_scroll` presente vs. esperar `draw.dt`) y el fix de selector acotado a `$grid`
(documentado en tarea JKmate #6655), pero vive en una plantilla que este formulario no usa
directamente -- hay que replicar la misma lógica dentro del propio evento JS de
`GRID_NOTIFICACIONES`.

## Goals / Non-Goals

**Goals:**
- Reproducir exactamente el patrón visual y de timing de `mostrarMensajeVacio()` para
  `GRID_NOTIFICACIONES`, sin tocar la plantilla "Portal de Tickets".
- Decidir en qué evento JK3 real de `GRID_NOTIFICACIONES` engancha esta lógica.

**Non-Goals:**
- No se toca la lógica de carga de datos ni `PROC_LIST_NOTIF_MSJ_TICKET`.
- No se generaliza `mostrarMensajeVacio()` a una función compartida entre plantilla y formulario
  (fuera de alcance según `proposal.md`).

## Decisions

**Dónde enganchar la lógica: evento de carga/draw de la grilla, no `ONPINTARCELDA`.**

Según `jk3-javascript-conventions`, `ONPINTARCELDA` se dispara por celda pintada (recibe
`columna`/`valor` implícitos y debe terminar con `return valor;`) — no es el lugar correcto para
una lógica de "toda la grilla no tiene filas", que es un concepto de grilla completa, no de celda.
El patrón de referencia (`mostrarMensajeVacio()`) ya resuelve esto enganchándose al evento
`draw.dt` de DataTables (vía `$grid.one("draw.dt", ...)`) cuando el wrapper todavía no existe, o
pintando directo si `.dataTables_scroll` ya está en el DOM — mismo criterio a replicar acá.

Antes de implementar, verificar contra `listar_catalogo_eventos`/`AGENTS.md` del formulario
`notificaciones` cuál es el evento disponible equivalente al punto donde se llama
`FuncionesGrillas.llenarGrilla(...)` para `GRID_NOTIFICACIONES` (alta probabilidad: el callback de
éxito del webservice que carga la grilla en `GRID_NOTIFICACIONES_ONLOAD`/evento de carga de datos
del formulario) y enganchar ahí la función que replica `mostrarMensajeVacio()`, en vez de
`ONPINTARCELDA`. Esta verificación es mecánica (consultar el catálogo real del formulario) y no
cambia el comportamiento observable descrito en la spec, por lo que no bloquea la propuesta.

**Selectores acotados a `GRID_NOTIFICACIONES`, nunca globales.**

Replicar el fix de la tarea JKmate #6655: usar siempre `$grid` (el contenedor de
`GRID_NOTIFICACIONES`) como raíz de los selectores (`.dataTables_scroll`,
`.mensaje-sin-resultados`), nunca `$(".dataTables_scroll")` sin acotar. Esto es lo que garantiza
el aislamiento frente a otras grillas (`notificaciones/estado-vacio-grilla-notificaciones` -
Requirement: Aislamiento frente a otras grillas en la misma página).

**No generalizar `mostrarMensajeVacio()` a una función compartida.**

Alternativa descartada: mover `mostrarMensajeVacio()` de la plantilla a un lugar común e
invocarla desde `notificaciones`. Se descarta porque el formulario `notificaciones` no usa la
plantilla "Portal de Tickets" y `proposal.md` deja explícito que modificarla está fuera de
alcance; replicar la lógica (misma estructura HTML, mismo criterio de timing) en el propio evento
del formulario es más simple y no introduce un acoplamiento nuevo entre plantilla y formulario.

## Risks / Trade-offs

- [Duplicación de lógica entre la plantilla y el formulario] → Aceptado conscientemente (ver
  decisión anterior); si en el futuro aparece un tercer lugar que necesite el mismo patrón, ahí sí
  evaluar extraer una función compartida.
- [El evento real disponible para `GRID_NOTIFICACIONES` no sea el esperado] → Mitigado
  verificando contra el catálogo de eventos del formulario antes de escribir el código (ver
  decisión de enganche).
