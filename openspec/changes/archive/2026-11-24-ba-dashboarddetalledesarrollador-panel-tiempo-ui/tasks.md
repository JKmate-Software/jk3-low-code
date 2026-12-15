## 1. Ocultar div decorativo

- [x] 1.1 Localizar el markup del `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO` del panel "En que se fue el
  tiempo" en el formulario `abm/dashboardDetallexDesarrollador`, e identificar si el div `d-flex
  rounded-3 overflow-hidden mb-3` es markup estático del control o se genera desde el evento que
  arma el listado.
- [x] 1.2 Ocultar ese div (clase CSS `d-none` o remoción del markup, según corresponda) usando
  `modificar_control` si es parte del HTML estático del htmlbox, o editando directamente el `.js`
  del evento si lo genera código ya existente. Verificar que ya no aparezca visible al recargar
  el formulario.

## 2. Padding del contenedor

- [x] 2.1 Agregar la clase `p-3` al control `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO` con
  `modificar_control`. Verificar que la clase quede reflejada en el control tras la modificación.

## 3. Dot por tipo de tarea

- [x] 3.1 Agregar un dot (punto) a la izquierda del nombre del tipo de tarea en cada
  `<li class="py-1">` del listado, editando el `.js` del evento existente que arma ese listado
  (no crear un evento nuevo). Verificar que el resto del contenido de cada `<li>` (ej. valor de
  tiempo) se mantiene intacto.

## 4. Compilación y verificación

- [x] 4.1 Ejecutar `compilar_y_previsualizar` tras aplicar los cambios de los puntos 1 a 3 y
  esperar `exitoso: true`.
- [x] 4.2 Releer en frío (lectura fresca, buscando el `ID` puntual) el `form.json`/`form.html`
  resultante para confirmar que el div decorativo quedó oculto, que `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO`
  tiene la clase `p-3`, y que el markup del listado incluye el dot por ítem.

## 5. Testing

**Testing automatizado (Playwright)**
- [x] 5.1 Crear o actualizar `playwright/specs/dashboarddetallexdesarrollador.spec.js` cubriendo:
  el div `d-flex rounded-3 overflow-hidden mb-3` no está visible en el panel "En que se fue el
  tiempo"; `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO` tiene la clase `p-3`; cada `<li class="py-1">` del
  listado contiene un dot a la izquierda del nombre del tipo de tarea.

**Verificación manual**
- [x] 5.2 Revisar visualmente el panel "En que se fue el tiempo" en la instancia real (con datos
  con múltiples tipos de tarea) para confirmar que el layout no se rompe y que el dot se ve
  correctamente alineado. Requiere confirmación del desarrollador (captura o descripción
  explícita de lo visto).
