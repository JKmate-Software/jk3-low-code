## Context

El panel de filtros de `misTicketsInterno` (`170421179-misTicketsInterno`) es el control `PANEL
COLLAPSE` (`COD_TIPO_CONTROL` 201) referenciado en el DOM como `#CONTROL_FORM_17042357`. Hoy
`CONTROL_FORM_17042358_CLICK` (evento de `BTN_FILTROS`) solo ejecuta
`$('#CONTROL_FORM_17042357').collapse('toggle')`, usando el collapse nativo de Bootstrap (empuja el
listado). `BTN_LIMPIAR` vive hoy como control hermano fuera del panel.

`misTareas` (`170421183-misTareas`) ya resolvió el mismo problema para su propio panel
(`#COLLAPSE_FILTROS-COLLAPSE`, disparado por `BTN_FILTROS`) con las funciones
`abrirFiltrosPopover`/`cerrarFiltrosPopover`/`toggleFiltrosPopover` en
`170421183-FORM_SCRIPTS.js` (ver `openspec/changes/ba-mis-tareas-filtros-popover/design.md` para el
rationale completo de por qué no se usa `.popover()` nativo). La única diferencia funcional
requerida acá es el anclaje: en `misTareas` el panel se alinea al borde **izquierdo** del botón
(`left: botonFiltros.position().left`, clamped al ancho disponible); en `misTicketsInterno`,
`BTN_FILTROS` está al fondo a la derecha de la pantalla, así que el panel debe alinearse a su borde
**derecho**.

Ver `proposal.md` - Why / What Changes para la motivación completa.

## Goals / Non-Goals

**Goals:**
- Replicar el mecanismo de `misTareas` (mismo elemento DOM reposicionado, mismo patrón de
  apertura/cierre/click-afuera) en `misTicketsInterno`, cambiando únicamente la fórmula de anclaje
  de izquierda a derecha.
- Mover `BTN_LIMPIAR` dentro del panel flotante.
- Dejar explícito dónde vive el nuevo JS para que `tasks.md` lo desglose en pasos concretos.

**Non-Goals:**
- No se define aquí ningún cambio de campos de filtro, datasets ni lógica de búsqueda (sin cambios).
- No se evalúa un mecanismo de anclaje genérico/reusable entre formularios — cada formulario JK3
  mantiene su propio `eventos/<id>-FORM_SCRIPTS.js`; no hay módulo JS compartido entre formularios
  en esta plataforma Low-Code, así que la función se duplica con la variante de anclaje a la derecha
  en vez de extraerse a un lugar común.

## Decisions

**Decisión 1 — Reusar el mismo patrón de `misTareas` (reposicionar el elemento DOM original en vez
de `.popover()` nativo de Bootstrap), por el mismo motivo ya validado ahí.**
El popover nativo clona el contenido a un `.popover-body` dinámico y rompe bindings de `SELECT AJAX`
/`INPUT DATE2`. Se mantiene el control `#CONTROL_FORM_17042357` como el mismo elemento del DOM,
mostrado/ocultado con `.show()/.hide()` + `position: absolute`, igual que
`abrirFiltrosPopover`/`cerrarFiltrosPopover` en `misTareas`.

**Decisión 2 — Fórmula de anclaje a la derecha: `right` en vez de `left`.**
La función `abrirFiltrosPopover` de `misTareas` calcula
`leftPanel = Math.max(0, Math.min(botonFiltros.position().left, anchoDisponible - anchoPanel))` y
fija `{ left: leftPanel, right: 'auto' }`. Para anclar a la derecha, se calcula el offset desde el
borde derecho del contenedor en vez del izquierdo:
`rightBoton = anchoDisponible - (botonFiltros.position().left + botonFiltros.outerWidth())` y se
fija `{ right: Math.max(0, rightBoton), left: 'auto' }` — de forma que el borde derecho del panel
coincida con el borde derecho del botón, y el panel crezca hacia la izquierda. Se clampea a `0` como
mínimo (nunca un `right` negativo que empuje el panel fuera del viewport) igual que `misTareas`
clampea `left` a `0`.

**Decisión 3 — Cierre por click-afuera con listener en `document`, scopeado por namespace de
evento.**
Mismo mecanismo que `misTareas`: `$(document).on('click.filtrosPopoverMisTicketsInterno', ...)`
agregado al abrir, removido al cerrar. Se usa un namespace distinto al de `misTareas`
(`filtrosPopoverMisTicketsInterno` en vez de `filtrosPopover`) porque son formularios/eventos
independientes — no hay riesgo de colisión real (cada formulario corre en su propio contexto de
página), pero el namespace descriptivo evita ambigüedad si en algún momento se audita el JS de
ambos formularios en conjunto.

**Decisión 4 — El código va en el evento existente `CONTROL_FORM_17042358_CLICK`, sin crear evento
nuevo; funciones auxiliares en `SCRIPT`.**
Mismo criterio que `misTareas`: el disparador sigue siendo el mismo botón/evento, así que no aplica
`crear_evento_control`. La lógica de mostrar/ocultar y el listener de click-afuera se extraen a
funciones camelCase en `SCRIPT` (ej. `abrirFiltrosPopoverMisTicketsInterno()`,
`cerrarFiltrosPopoverMisTicketsInterno()`, `toggleFiltrosPopoverMisTicketsInterno()`), y
`CONTROL_FORM_17042358_CLICK` solo invoca el toggle.

**Decisión 5 — Mover `BTN_LIMPIAR` dentro del panel con `mover_control` (tool MCP), sin
recrearlo.**
`BTN_LIMPIAR` ya existe como control hermano del panel; se reubica como hijo del `PANEL COLLAPSE`
(`#CONTROL_FORM_17042357`) usando la tool `mover_control`, preservando su evento existente
(`*_BTN_LIMPIAR_CLICK`) sin cambios de lógica — solo cambia su posición estructural dentro del
árbol de controles del formulario.

**Decisión 6 — Ancho fijo del panel como clase CSS dedicada (nunca `style=` inline), igual que
`misTareas`.**
Mismo razonamiento que Decisión 3.1 de `ba-mis-tareas-filtros-popover/design.md`: al convertirse en
panel flotante (`position: absolute`), el control deja de participar del grid `RESPONSIVE`, y el
ancho fijo (350-450px) se resuelve con una clase CSS propia (ej. `.filtros-popover`) aplicada vía la
propiedad de clases del control, no vía `style` inline.

## Risks / Trade-offs

- [Riesgo] La fórmula de anclaje a la derecha puede desalinearse si `BTN_FILTROS` está muy cerca del
  borde izquierdo del contenedor en alguna resolución angosta (el panel de 350-450px podría no tener
  espacio hacia la izquierda) → Mitigación: clampear también un mínimo de `left` implícito (si
  `anchoDisponible - anchoPanel < 0`, fijar `right: 0` de todos modos y dejar que el navegador
  recorte con scroll horizontal del contenedor si existiera, igual que el criterio ya aceptado en
  `misTareas` para su propio clamp); validar visualmente en desktop y en una resolución angosta antes
  de dar el cambio por terminado (mismo criterio de aceptación que `misTareas`).
- [Riesgo] Duplicar las funciones de `misTareas` en vez de compartir código entre formularios puede
  generar drift si más adelante se corrige un bug en una de las dos copias y no en la otra →
  Mitigación: aceptado como trade-off consciente (no hay mecanismo de JS compartido entre
  formularios en esta plataforma); se deja documentado acá y en el propio código (comentario
  referenciando ambas capabilities) para que un futuro fix recuerde revisar la otra copia.
- [Riesgo] Mover `BTN_LIMPIAR` de posición estructural podría alterar su `RESPONSIVE`/layout si
  dependía de ser hermano de otros controles fuera del panel → Mitigación: revisar su `RESPONSIVE`
  actual antes de mover y ajustarlo si hace falta tras `compilar_y_previsualizar`, verificando
  visualmente que se vea agrupado con el resto de los filtros.
