## Context

Todo el alcance vive en `JK3-ADA/Forms/170421183-misTareas/`. Relevamiento ya hecho sobre el estado
real del formulario (no se asume nada de documentación vieja):

- `#modal-select-etiqueta` (`COD_PROCESO_SISTEMA_CONTROL` 170772682) tiene como único hijo directo a
  `grillaSelEtiqueta` (170772683, `COD_TIPO_CONTROL` 20 = grilla, clase `tabla-select`) — sin ningún
  panel envolvente (`form.json:2339-2420`).
- El patrón `panel-sin-header` ya existe en este mismo formulario: un control `PANEL`
  (`COD_TIPO_CONTROL` 11) con `CLASE: "panel-sin-header"` como padre directo de la grilla (ver
  `CONTROL_FORM_17042425`/`CONTROL_FORM_17042421`, `form.json:1832-1864`). Mismo patrón a replicar.
- El badge de color por `COLOR` de etiqueta ya está resuelto en JS para otro listado:
  `renderizarEtiquetasPersonales` (`170421183-FORM_SCRIPTS.js:3109-3125`) arma
  `'badge ' + (etiqueta.COLOR ? 'badge-' + etiqueta.COLOR : '')`. Mismo criterio a reusar vía
  `onPintarCelda` de la columna `NOMBRE` de `grillaSelEtiqueta`.
- La `kanban-card` se genera en una función de template literal (línea ~891-937 del mismo archivo).
  Hoy la etiqueta vive en la fila de cabecera (línea 900) con `badge-etiqueta-kanban ${badge-<color>}`.
  La fecha de compromiso vive en una fila separada más abajo (líneas 923-934), junto al badge de
  prioridad.
- La capability `misTareas/etiquetas-personales-usuario` ya define (`openspec/specs/...`) que la
  Plantilla "Portal de Tickets" tiene una clase `.text-<color>` por cada `.badge-<color>` vigente,
  con el mismo color de texto que el `color` del badge — ya disponible, no hace falta crearla.
- `verDetalleTarea` (línea ~652) es la única función que puebla tanto el modal de detalle
  (`#etiqueta-ticket`, línea 765-770) como la precarga del modal de edición
  (`#txtEtiquetaAEA`/`codEtiquetaAEA`/`colorEtiquetaAEA`, línea 726-739) — ambos a partir de la misma
  `tarea` resuelta por clave en `window.tareasMap`. A simple lectura, ambos bloques ya actualizan sus
  campos por tarea (no hay ningún valor fijo hardcodeado) — ver sección Decisiones sobre cómo encarar
  esto en tasks.md.

## Goals / Non-Goals

**Goals:**
- Unificar la presentación de la etiqueta personal en las 4 superficies de `abm/misTareas` que la
  muestran: selector (`grillaSelEtiqueta`), kanban-card, detalle y edición.
- Dejar la kanban-card con la etiqueta semánticamente agrupada junto a la fecha de compromiso, con
  un estilo (`text-<color>` + ícono) menos "ruidoso" que un badge en una card ya densa.

**Non-Goals:**
- No se toca la lógica de alta/baja de etiquetas personales (modal "Etiquetas",
  `crearEtiquetaPersonal`/`PROC_LIST_ETIQUETAS_PERSONALES`).
- No se agregan colores nuevos a la paleta (`misTareas/etiquetas-personales-usuario` ya la fija en
  7 + "sin color").
- No se decide en este design si los dos bugs reportados tienen una causa raíz distinta a la
  esperada — eso se investiga como primer paso de `tasks.md`, no se asume de antemano.

## Decisions

1. **Panel envolvente por `mover_control`, no por recrear la grilla.** Se crea un `PANEL`
   (`crear_control`, `COD_TIPO_CONTROL` 11, `CLASE: "panel-sin-header"`) como hijo de
   `modal-select-etiqueta`, y se reubica `grillaSelEtiqueta` dentro con `mover_control` — evita
   recrear la grilla (con sus columnas ya configuradas) desde cero.
2. **Badge de columna vía `onPintarCelda` de columna, no post-procesado en JS del formulario.** Es
   el evento ya resuelto por el esquema de columnas de grilla (`crear_evento_columna_grilla` sobre
   la columna `NOMBRE` de `grillaSelEtiqueta`) — el handler recibe `columna`/`valor` implícitos y
   debe terminar con `return valor;` (convención JK3 JS). Se arma el mismo HTML que
   `renderizarEtiquetasPersonales` ya usa (`'badge ' + (COLOR ? 'badge-' + COLOR : '')`), leyendo
   `COLOR` de la fila (no solo `valor`, que es el campo `NOMBRE`) vía el parámetro de fila que
   expone el evento.
3. **Reubicación de la etiqueta en la kanban-card: edición directa del evento ya existente.** La
   función de render de la card ya existe (no es un evento nuevo), así que se edita directo el `.js`
   (regla general del repo: evento ya existente se edita a mano, no se recrea). Se quita el `<span>`
   de etiqueta de la fila de cabecera (línea 900) y se agrega, dentro del bloque de
   `mostrarFechaCompromiso` (líneas 925-930), una fila nueva condicionada a `tarea.ETIQUETA_NOMBRE`
   con `<div class="icon-tag"></div>` + `<span class="text-<color>">`.
4. **Investigar antes de asumir causa de los bugs de detalle/edición.** La lectura actual de
   `verDetalleTarea` no muestra ningún valor hardcodeado — ambos bloques (`#etiqueta-ticket` y
   `#txtEtiquetaAEA`) ya recalculan por `tarea` en cada llamada. Antes de tocar código, `tasks.md`
   incluye un paso de reproducción manual (abrir detalle de dos tareas con etiquetas distintas, y
   luego editar desde el detalle) para confirmar si el bug persiste con el código actual o si ya fue
   corregido por un cambio previo no reflejado en la tarea JKmate — y recién then localizar la causa
   real si el bug se reproduce (ej. un flujo alternativo de apertura que no pasa por
   `verDetalleTarea`, o un remanente de `.val()` que no se limpia en algún otro handler).

## Risks / Trade-offs

- [Quitar la etiqueta de la cabecera de la kanban-card puede dejar esa fila con menos información
  "de un vistazo" si el usuario dependía de verla ahí] → Mitigación: la etiqueta sigue visible en la
  misma card, solo reubicada; los criterios de aceptación de la tarea JKmate ya piden exactamente
  este movimiento.
- [El evento `onPintarCelda` de columna corre por cada celda renderizada de `grillaSelEtiqueta` — si
  la grilla llegara a tener muchas etiquetas, el costo es marginal (solo arma un string), no hay
  riesgo de performance real].
- [Si los bugs de detalle/edición no se reproducen con el código actual, el change igual deja
  documentado (requirement + scenario) el comportamiento esperado, evitando una regresión futura] →
  no es un riesgo bloqueante, es el resultado esperado de la investigación del punto 4.
