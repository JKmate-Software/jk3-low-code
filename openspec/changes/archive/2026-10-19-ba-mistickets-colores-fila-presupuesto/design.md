## Context

Ver `proposal.md` - Why. El fondo de fila de `GRID_MISTICKETS` ya se resuelve en
`armarFilasGrilla`/`GRID_MISTICKETS_ONPINTARCELDA.js` (ver `misTicketsInterno/fila-presupuesto-pendiente`).
Lo que falta es que el resto de los elementos con color propio de esa misma fila (badge `ESTADO`,
texto `PRIORIDAD`, número de ticket, dots/texto de `PRESUPUESTO`, texto/dot de `AGENDA`, etiquetas
"SIN ASIGNAR") reaccionen a ese mismo fondo en vez de usar siempre el mismo color fijo.

Dos piezas de color están fuera de este formulario:
- `getEstiloEstado`/`getEstiloPrioridad`: helpers globales de plataforma, no están en
  `JK3-ADA/Forms/170421179-misTicketsInterno/` (confirmado buscando en `eventos/` y `api/` del
  formulario) — hay que ubicarlos en otro formulario/librería compartida recién al implementar.
- `FuncionesGrillas.pintarFila` (`api/cFuncionesGrillas.js:199`): pinta el `<tr>`, es compartida con
  otros formularios (`control_horarios_desarrolladores`) — no se toca (ver proposal.md - Impact).

## Goals / Non-Goals

**Goals:**
- Centralizar la resolución de "color de elemento según fondo de fila" en una única función de
  `SCRIPT` de `eventos/170421179-FORM_SCRIPTS.js`, reusada por todos los elementos afectados, en vez
  de repetir la lógica de variante en cada lugar donde se arma HTML de la fila.
- Dejar una estructura de datos (tabla/objeto) que mapee fondo → color por elemento, fácil de ajustar
  tras la validación visual, sin tocar la lógica de qué fondo le toca a cada fila.

**Non-Goals:**
- No se decide en este documento el valor hex final de cada variante — eso depende de ver el
  resultado real de `getEstiloEstado`/`getEstiloPrioridad` (helpers externos, hoy desconocidos para
  este formulario) y de la validación visual pedida en los criterios de aceptación. Las specs de este
  change definen el contrato (cuándo debe haber variante y con qué contraste), no los valores finales.
- No se decide el mecanismo de medición de contraste (fórmula WCAG, herramienta, etc.) — la
  validación es visual/manual, como ya indica la tarea de origen.

## Decisions

### Una función central `obtenerColorFilaPorFondo(colorFondo, tipoElemento, colorBase)` en SCRIPT
En vez de resolver la variante de color en cada punto donde se arma HTML de la fila
(`armarFilasGrilla`, `armarHtmlPresupuesto`), se agrega una única función de `SCRIPT` en
`FORM_SCRIPTS.js` que, dado el color de fondo ya resuelto para esa fila y un identificador de
elemento (`ESTADO`, `PRIORIDAD`, `TICKET`, `PRESUPUESTO_APROBADO`, `PRESUPUESTO_RECHAZADO`,
`PRESUPUESTO_PENDIENTE`, `AGENDA_VENCIDA`, `AGENDA_VIGENTE`, `AGENDA_DOT_PROPIA`,
`AGENDA_DOT_PROPIA_HOY`, `SIN_ASIGNAR`), devuelve el color final a aplicar (la variante si el fondo la
requiere, o `colorBase` sin cambios si ese fondo ya tiene contraste suficiente). Alternativa
descartada: resolver la variante inline en cada `if` de color existente — se descarta porque
duplicaría la tabla fondo→variante en varios lugares de `armarFilasGrilla`/`armarHtmlPresupuesto`, con
riesgo de que una corrección post-validación visual se aplique en un lugar y se olvide en otro.

### Tabla de variantes como constante de `SCRIPT`, no hardcodeada en los `if`
Las variantes de color por combinación fondo×elemento se declaran en una única constante de
`SCRIPT` (p. ej. `VARIANTES_COLOR_FILA`), en hex (`#rrggbb`), con un comentario por variante que
documente de qué tono existente se reusa (mismo criterio que ya aplica
`GRID_MISTICKETS_ONPINTARCELDA.js` con `#F39C12`). Mantener esto como datos en vez de lógica dispersa
permite ajustar un valor tras la validación visual sin tocar la función que arma el HTML de la fila.

### Extender getEstiloEstado/getEstiloPrioridad solo si es viable sin tocar su firma para otros formularios
Al implementar, primero ubicar dónde viven `getEstiloEstado`/`getEstiloPrioridad`. Si aceptan (o se
les puede agregar sin romper compatibilidad) un parámetro opcional de fondo de fila, se extienden ahí
y `armarFilasGrilla` les pasa el fondo ya resuelto. Si modificarlos arriesga a otros formularios que ya
los usan sin ese parámetro, se resuelve la variante de `ESTADO`/`PRIORIDAD` con un wrapper local en
`armarFilasGrilla` que llama al helper original y después ajusta el color vía
`obtenerColorFilaPorFondo`, sin tocar el helper de plataforma. Esta decisión se confirma recién al ver
el código real de esos helpers (no están en este formulario).

## Risks / Trade-offs

- [El valor final de cada variante se define recién en implementación, al no conocerse hoy el color
  real que devuelven `getEstiloEstado`/`getEstiloPrioridad`] → Mitigación: `tasks.md` incluye
  localizar esos helpers y validar visualmente cada combinación fondo×elemento antes de cerrar la
  tarea (ya exigido por los criterios de aceptación de la tarea JKmate #6382).
- [Agregar una variante por combinación puede generar una matriz grande (4 fondos × ~10 elementos) de
  valores a mantener] → Mitigación: la tabla de variantes es una única constante de datos; varias
  combinaciones no necesitan variante (p. ej. fondo crema, casi blanco) y quedan documentadas como
  "sin cambio" en vez de duplicar el color base.
- [Si `getEstiloEstado`/`getEstiloPrioridad` resultan compartidos por otros formularios con una firma
  que no admite extensión segura] → Mitigación: resolver esos dos casos con un wrapper local en
  `armarFilasGrilla` (ver Decisions), sin modificar el helper de plataforma.

## Migration Plan

- Cambios puramente de JS de eventos ya existentes — no hay migración de datos ni de esquema.
- Tras cada tanda de cambios, `compilar_y_previsualizar` y revisión visual manual de
  `GRID_MISTICKETS` en modo normal y en modo reducido, con casos reales/de prueba de los 4 estados de
  presupuesto (ver criterios de aceptación de la tarea JKmate #6382).
- Sin rollback especial: al ser edición directa de `.js` de eventos ya existentes, revertir es
  restaurar la versión anterior del archivo si hiciera falta.
