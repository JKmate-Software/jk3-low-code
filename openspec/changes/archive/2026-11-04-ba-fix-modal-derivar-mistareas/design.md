## Context

Ver `proposal.md` - Why. Cambio acotado a un único formulario (`misTareas`) y tres controles ya
existentes dentro de `#modal-derivar`; no hay arquitectura nueva ni dependencias externas
involucradas.

## Goals / Non-Goals

**Goals:**
- Corregir el `DATASET` de `#selDesDerivar` para que invoque `PROC_GET_DESARROLLADORES` sin
  parámetros.
- Ajustar el `RESPONSIVE` de `#selTipoDerivar` y `#selDesDerivar` a un ancho proporcional al
  contenido.
- Corregir el espacio vertical desproporcionado entre `#nombreAsigDerivar` y la fila de selects.
- Corregir la altura excesiva de `#selTipoDerivar`/`#selDesDerivar` (se ven como listbox expandido
  en vez de un dropdown compacto).
- Cambiar el label de `#txtNotaDerivar` de "Motivo" a "Descripción".
- Agregar un asterisco rojo junto al label de cada campo obligatorio del modal (`#nombreAsigDerivar`,
  `#selTipoDerivar`, `#selDesDerivar`, `#txtNotaDerivar`).

**Non-Goals:**
- No se toca la lógica de `#BTN_DERIVAR` ni el webservice que ejecuta la derivación.
- No se modifica `PROC_GET_DESARROLLADORES`.
- No se tocan otros modales del formulario salvo como referencia visual.
- No se extiende el indicador de campo obligatorio (asterisco rojo) a otros modales/formularios: se
  revisó `form.html` de `misTareas` y no existe una convención previa de este tipo en ningún otro
  lugar del formulario, así que introducir el patrón más allá de `#modal-derivar` queda fuera de
  alcance salvo pedido explícito del desarrollador.

## Decisions

- Usar `modificar_control` (tool MCP) para cambiar el `DATASET` de `#selDesDerivar` de
  `SELECT * FROM PROC_GET_DESARROLLADORES(0)` a `SELECT * FROM PROC_GET_DESARROLLADORES`, en vez de
  tocar el procedure: la causa raíz es la invocación con un parámetro inexistente, no el procedure en
  sí (ver proposal.md - Why).
- Usar `col-md-6` en el `RESPONSIVE` de `#selTipoDerivar` y `#selDesDerivar` (uno al lado del otro)
  en vez de mantenerlos en `col-12` apilados, siguiendo la convención del repo de controlar anchos
  exclusivamente vía `RESPONSIVE` con clases Bootstrap. Alternativa descartada: anchos fijos en
  línea, prohibidos por convención (`CLAUDE.md`).
- La causa raíz de la altura excesiva de los selects todavía no está confirmada (hipótesis: el
  `<select>` generado se está renderizando como listbox expandido, no como dropdown compacto -
  posiblemente por un atributo/propiedad del control como `multiple` o un `size` implícito). Antes de
  aplicar un fix hay que confirmarlo inspeccionando las propiedades reales del control (vía
  `consultar_pedido_formulario`/`obtener_estado_formulario` o revisando el `form.html` compilado), no
  asumirla de antemano.
- El label de `#txtNotaDerivar` se corrige a "Descripción" (valor de la propiedad de label del
  control, vía `modificar_control`) en vez de "Motivo", porque el campo se usa para registrar la
  descripción de la derivación, no un motivo separado.
- El asterisco rojo de campo obligatorio se implementa como ajuste local a los 4 labels de
  `#modal-derivar`, usando las propiedades de estilo/label ya disponibles en `modificar_control` -
  nunca HTML/CSS en línea agregado a mano, ya que `form.html` es de solo lectura.

## Risks / Trade-offs

- [Cambiar el `DATASET` puede exponer un campo/orden distinto si `PROC_GET_DESARROLLADORES` difiere
  de lo esperado] → Mitigar verificando con `compilar_y_previsualizar` y revisando el `form.html`
  resultante que el select liste desarrolladores reales antes de dar la tarea por terminada.
- [Achicar el ancho de los selects a `col-md-6` podría verse apretado si el modal es más angosto de
  lo esperado] → Mitigar revisando visualmente el modal compilado; si no entra bien, ajustar a
  `col-md-12`/`col-md-8` según corresponda, siempre vía `RESPONSIVE`.
- [La causa raíz de la altura excesiva de los selects puede no tener una propiedad directa expuesta
  por `modificar_control`] → Mitigar revisando primero las propiedades del control antes de prometer
  un fix puntual; si no hay una propiedad que lo resuelva, volver con el desarrollador antes de
  improvisar un workaround fuera de convención.
