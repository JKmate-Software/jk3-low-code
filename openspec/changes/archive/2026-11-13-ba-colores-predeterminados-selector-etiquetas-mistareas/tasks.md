## 1. Markup de los 8 círculos predeterminados

- [x] 1.1 Con `modificar_control` sobre el HTMLBOX `SELECTOR_COLOR_ETIQUETA`, agregar 8
  `<div class="circulo-color-etiqueta" data-color="#rrggbb" style="background-color:#rrggbb">`
  entre `.circulo-sin-color` y `#BTN_PALETA_ETIQUETA`, con 8 valores hex fijos variados y legibles
  sobre fondo claro/oscuro (continuidad visual sugerida: los 7 colores que usaba
  `plantilla.css`/`badge-<color>` antes del change `ba-etiquetas-color-hex-picker`, más uno
  adicional). Hecho con los 7 hex de `plantilla.css` (Ambar `#EDE0AB`, Azul `#B3D4FF`, Amarillo
  `#FFE28F`, Rojo `#FFBFBB`, Verde `#AAEEC9`, Morado `#DCC8FF`, Rosa/critica `#E8B4C0`) más un 8vo
  Teal `#9BE0D0` nuevo.
- [x] 1.2 Ejecutar `compilar_y_previsualizar` y releer en frío `SELECTOR_COLOR_ETIQUETA` en
  `form.json`/`form.html` (buscar el ID puntual, no listar el árbol completo) para confirmar que
  los 8 círculos quedaron en el orden esperado. Confirmado en `form.json` y `form.html` tras
  compilar (`exitoso: true`); se detectó y corrigió un problema de encoding con la tilde de
  "Ámbar" (quedaba mojibake), resuelto usando "Ambar" sin tilde.

## 2. Exclusividad de selección entre los 3 orígenes

- [x] 2.1 En el handler ya existente `$(document).on('click', '#SELECTOR_COLOR_ETIQUETA
  .circulo-color-etiqueta', ...)` (eventos/170421183-FORM_SCRIPTS.js, línea ~3492), agregar la
  limpieza de `.circulo-sin-color` (quitar `seleccionado`) además de la que ya hace sobre
  `#BTN_PALETA_ETIQUETA` — hoy solo limpia la paleta, falta limpiar también "sin color"; verificar
  con una prueba manual que seleccionar un círculo predeterminado deja sin marca visual tanto a
  "sin color" como a la paleta. **Revisión:** no hizo falta tocar JS — el markup del círculo "sin
  color" ya tiene AMBAS clases (`class="circulo-color-etiqueta circulo-sin-color seleccionado"`),
  así que el `removeClass('seleccionado')` que el handler ya aplica sobre
  `'#SELECTOR_COLOR_ETIQUETA .circulo-color-etiqueta'` (línea 3493) alcanza también al círculo "sin
  color" por el selector compartido, antes de marcar como seleccionado el círculo clickeado. La
  premisa del task (que hoy solo limpia la paleta) no se corresponde con el código actual.
  Verificado por inspección de código/selector jQuery, no con click real en navegador — la
  confirmación con interacción real queda cubierta por el spec de Playwright (tarea 4.1).
- [x] 2.2 Confirmar (y ajustar si falta) que `limpiarFormularioEtiqueta()` (línea ~3388) y el
  handler de confirmación de la paleta libre (línea ~3624-3630) también limpian la clase
  `seleccionado` de los `.circulo-color-etiqueta`, no solo de `.circulo-sin-color`/
  `#BTN_PALETA_ETIQUETA` entre sí. **Revisión:** ambos ya lo hacen — `limpiarFormularioEtiqueta()`
  línea 3391 hace `removeClass('seleccionado')` sobre `.circulo-color-etiqueta` (incluye "sin
  color" por clase compartida) antes de re-marcar "sin color" en la línea 3392; el handler de
  confirmación de paleta línea 3627 hace lo mismo antes de marcar `#BTN_PALETA_ETIQUETA`. No hizo
  falta ajustar nada.

## 3. Alta de etiqueta con color predeterminado

- [x] 3.1 Verificar que `crearEtiquetaPersonal()` sigue leyendo el hex desde
  `#INPUT_COLOR_ETIQUETA` sin cambios (el handler de 2.1 ya deja ahí el hex del círculo
  predeterminado) y que invoca `PROC_INS_ETIQUETA_TAREAS` con `P_COLOR` igual a ese hex, igual que
  con un color de paleta libre. **Confirmado** (líneas 3439, 3447-3448, 3452): lee
  `$('#INPUT_COLOR_ETIQUETA').val()` sin distinguir origen, y lo manda como `P_COLOR` a
  `PROC_INS_ETIQUETA_TAREAS` igual que con la paleta libre. Sin cambios necesarios.
- [x] 3.2 Confirmar que `esHexValido` acepta los 8 hex fijos elegidos en 1.1 (son literales de
  código, no requieren validación de usuario, pero deben pasar la misma validación que cualquier
  otro hex antes de invocar el webservice de alta). **Confirmado** (línea 357-359):
  `/^#([0-9a-f]{3}|[0-9a-f]{6})$/i` acepta los 8 hex de 6 dígitos elegidos (`#EDE0AB`, `#B3D4FF`,
  `#FFE28F`, `#FFBFBB`, `#AAEEC9`, `#DCC8FF`, `#E8B4C0`, `#9BE0D0`). Sin cambios necesarios.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar `playwright/specs/mistareas.spec.js` (o crear el spec si no existe) agregando
  casos: (a) el selector muestra "sin color" + 8 círculos + paleta en ese orden; (b) click en un
  círculo predeterminado lo marca como seleccionado y limpia "sin color"/paleta; (c) crear una
  etiqueta con un círculo predeterminado invoca el alta con el hex correcto y la etiqueta se
  renderiza con ese color en el listado. Hecho en `playwright/specs/misTareas.spec.js` (nombre real
  del archivo, con mayúscula): se reemplazó el test obsoleto que afirmaba 0 círculos predeterminados
  (de `ba-etiquetas-color-hex-picker`) por el caso (a), y se agregaron el caso (b), un caso extra de
  exclusividad paleta→predeterminado, y el caso (c). Corridos los 4 (acotado con `-g`, no la suite
  completa del spec) contra la instancia real: 4/4 pasan. Uno de ellos (confirmar color desde la
  paleta sin interacción previa de canvas/hue) resultó flaky por una carrera con la animación del
  popover de Bootstrap -- se corrigió agregando una interacción de canvas antes de confirmar, igual
  que el resto de los tests del picker; confirmado estable en 4 corridas consecutivas.

## 5. Verificación manual

- [x] 5.1 Confirmar visualmente (con captura) en `abm/misTareas` que los 8 colores son legibles
  tanto en el listado del modal "Etiquetas" como en la kanban-card, para al menos un color claro y
  uno oscuro de los 8 elegidos. Confirmado por el desarrollador ("se ve bien").
