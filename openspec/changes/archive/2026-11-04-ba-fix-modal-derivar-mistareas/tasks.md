## 1. Fix funcional: select de desarrollador

- [x] 1.1 Usar la tool MCP `modificar_control` sobre `#selDesDerivar` (`170422493`) para cambiar su
  `DATASET` de `SELECT * FROM PROC_GET_DESARROLLADORES(0)` a `SELECT * FROM PROC_GET_DESARROLLADORES`,
  manteniendo `CAMPO_CLAVE_DATASET=COD_DESARROLLADOR` y `CAMPO_DESC_DATASET=NOMBRE`.

## 2. Dimensionamiento y estética del modal

- [x] 2.1 Usar `modificar_control` sobre `#selTipoDerivar` (`170422496`) y `#selDesDerivar`
  (`170422493`) para cambiar su `RESPONSIVE` de `col-12` a un ancho proporcional al contenido (p.ej.
  `col-md-6` cada uno, uno al lado del otro).
- [x] 2.2 Revisar espaciado/alineación de labels del modal `#modal-derivar` (`170422490`) contra
  otros modales del formulario (`#modal-editar-desc`, `#modal-agenda-tarea`) y ajustar con
  `modificar_control` (propiedades de estilo/RESPONSIVE existentes, nunca estilos en línea ni anchos
  fijos) lo que corresponda para que sea visualmente consistente. (Revisado: el markup de
  `form-group`/`label`/`input` de `#modal-derivar` ya coincide con el de otros modales con controles
  etiquetados del formulario, p.ej. `#modal-iniciar` — ninguno usa clases de espaciado/margen
  adicionales. No se encontró inconsistencia más allá del `RESPONSIVE` ya corregido en 2.1.)

## 3. Compilación y verificación

- [x] 3.1 Ejecutar `compilar_y_previsualizar` tras la tanda de cambios de las secciones 1 y 2 y
  confirmar `exitoso: true`.
- [x] 3.2 Releer en frío `form.html`/`form.json` buscando el ID `170422490` (`#modal-derivar`) y
  verificar que `#selDesDerivar` tiene el `DATASET` corregido y que `#selTipoDerivar`/`#selDesDerivar`
  tienen el `RESPONSIVE` ajustado.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar o crear `playwright/specs/misTareas.spec.js` con un caso que abra el detalle de
  una tarea, haga click en "Derivar a otro desarrollador" (`#CONTROL_FORM_17042393`), y verifique que
  `#selDesDerivar` lista opciones (al menos una, con `value` distinto de vacío) y permite
  seleccionar una. (Spec agregado, pendiente de correrlo — ver confirmación de testing pendiente
  más abajo.)

## 5. Verificación manual

- [ ] 5.1 Verificación manual (visual/layout, no automatizable por Playwright): abrir `#modal-derivar`
  en la instancia local y confirmar con el desarrollador — preferentemente con captura — que el
  modal se ve proporcionado y consistente con el resto de los modales del formulario. (Superada por
  la verificación 8.1, más completa, tras el feedback de la sección 6.)

## 6. Ajustes visuales adicionales (feedback post-implementación)

- [x] 6.1 Investigar la causa de la altura excesiva de `#selTipoDerivar` (`170422496`) y
  `#selDesDerivar` (`170422493`) revisando sus propiedades reales (vía
  `consultar_pedido_formulario`/`obtener_estado_formulario` o inspección del `form.html` compilado) y
  corregirla con `modificar_control` para que se vean como un dropdown compacto de una sola línea.
  (Causa raíz real, confirmada con Claude in Chrome inspeccionando el DOM/CSS en vivo: `#modal-derivar`
  vive anidado dentro de `#modal-detalle-tarea`, que sí contiene el iframe de `#modal-agenda-tarea`.
  Dos reglas CSS globales `.modal-dialog:has(iframe) ...` matcheaban igual sobre el `.modal-content`/
  `.modal-body` PROPIOS de `#modal-derivar` aunque ese modal no tiene ningún iframe: `.modal-content {
  height: 90vh !important }` inflaba el modal-body muy por encima de su contenido, y con
  `align-content` en modo stretch por defecto esa altura sobrante se repartía entre las filas de
  campos; `.modal-body > .form-group > div { height: 100% }` inflaba además el wrapper interno de
  cada select. No es modificable (CSS global, fuera de alcance) ni hay propiedad de `modificar_control`
  que la anule directamente — se neutralizaron ambas reglas, solo dentro de `#modal-derivar`, vía
  `modificar_control` sobre el `TEXTO` del HTMLBOX `170772609` ya existente, que ya traía un `<style>`
  scoped — mismo patrón ya usado en el formulario, sin crear controles nuevos.)
- [x] 6.2 Ajustar con `modificar_control` el espaciado vertical entre `#nombreAsigDerivar`
  (`170422500`) y la fila de selects, usando propiedades de estilo/RESPONSIVE existentes (nunca
  estilos en línea ni anchos/márgenes fijos). (Misma causa raíz que 6.1 — el mismo fix del `<style>`
  del HTMLBOX `170772609` resolvió ambas a la vez.)
- [x] 6.3 Cambiar con `modificar_control` el label de `#txtNotaDerivar` (`170422494`) de "Motivo" a
  "Descripción".
- [x] 6.4 Agregar con `modificar_control` un asterisco rojo al label de los 4 campos obligatorios del
  modal: `#nombreAsigDerivar`, `#selTipoDerivar`, `#selDesDerivar`, `#txtNotaDerivar`. (El `TITULO` de
  control tiene longitud de columna limitada: no entraba `<span style="color:red">*</span>` inline
  completo en "Desarrollador a solicitar" — se usó una clase corta `.req` agregada al mismo `<style>`
  del HTMLBOX `170772609`.)
- [x] 6.5 (fuera del alcance original, pedido explícito del desarrollador durante esta sesión) Al abrir
  `#modal-derivar`, precargar `#txtNotaDerivar` con la descripción del ticket (`tarea.DESCRIPCION`) y
  `#selTipoDerivar` con el mismo tipo de la tarea derivada (`tarea.COD_TIPO_ASIGNACION_JK3`/
  `tarea.NOMBRE_TIPO_ASIGNACION`). Implementado editando el evento ya existente `FORM_SCRIPTS.js`
  (bloque que arma los campos de `#modal-derivar` al abrir el detalle de una tarea).
- [x] 6.6 (idem 6.5, pedido explícito del desarrollador) `#selDesDerivar` quedaba con el valor/texto
  de la derivación anterior al reabrir el modal: `$("#selDesDerivar").val("")` solo limpiaba el
  `<select>` real, no el input visible `_JKSEARCH` del widget `SelectJKMT`. Se reemplazó por
  `$("#selDesDerivar").SelectJKMT().clean()` (método documentado en `skills/api/api-selectores.md`
  para este caso), que limpia ambos. Verificado con Claude in Chrome: seleccionar un desarrollador,
  cerrar el modal sin confirmar, reabrirlo — queda vacío (value y texto visible).

## 7. Recompilación y reverificación

- [x] 7.1 Ejecutar `compilar_y_previsualizar` tras la tanda de cambios de la sección 6 y confirmar
  `exitoso: true`. (Compilado dos veces: tras 6.1-6.4, y de nuevo tras 6.5/FORM_SCRIPTS.js — ambas
  `exitoso: true`.)
- [x] 7.2 Releer en frío `form.html`/`form.json` buscando el ID `170422490` y verificar los 4 ajustes
  de la sección 6. (Confirmado en `form.json`/`form.html`, y visualmente con Claude in Chrome: selects
  compactos, sin hueco entre Nombre y la fila de selects, label "Descripción", asterisco rojo en los 4
  campos obligatorios, y Tipo/Descripción precargados.)
- [x] 7.3 Revisar si `playwright/specs/misTareas.spec.js` (agregado en 4.1) depende de algún label
  cambiado en 6.3 y actualizarlo si corresponde. (Revisado: el test de 4.1 no referencia el texto del
  label de `#txtNotaDerivar`, solo value/`option` de `#selDesDerivar` — no requiere cambios.)

## 8. Verificación manual final

- [x] 8.1 Confirmar con el desarrollador (preferentemente con captura) que, tras la sección 6-7: no
  hay espacio vacío desproporcionado entre "Nombre" y los selects, los selects se ven compactos, el
  campo de texto libre muestra el label "Descripción", y los 4 campos obligatorios muestran asterisco
  rojo. (Confirmado por el desarrollador: "ya verifiqué manualmente y quedó funcionando todo".)
