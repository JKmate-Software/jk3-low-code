## 1. Layout de fila individual — panel "En que se fue el tiempo"

- [x] 1.1 En `eventos/170771187-FORM_SCRIPTS.js`, dentro de `renderizarPanelEnQueSeFueElTiempo()`,
      comentar (con fecha + `soporte@jkmatesoftware.com`, sin borrar) el marcado de la barra
      horizontal segmentada superior y el template de fila actual (círculo + nombre + horas/
      porcentaje al fondo).
- [x] 1.2 Reemplazar el template de cada fila por el layout pedido: nombre a la izquierda, horas en
      `<strong>` y porcentaje en `<span class="text-muted">` a la derecha en la misma línea, y
      debajo una barra de progreso Bootstrap individual (`.progress`/`.progress-bar`) con `width`
      igual al porcentaje de esa fila y color de `COLORES_TIPO_TAREA`/`COLOR_TIPO_TAREA_FALLBACK`
      (reusar el mapa existente, sin tocarlo). Verificar compilando (ver tarea 3.1) y abriendo el
      formulario que cada uno de los 7 tipos de tarea reales (Análisis I+D, DEFECTO, Desarrollo,
      Implementación, Sql, Test, UX/UI) muestra su fila con nombre/horas/porcentaje/barra propia y
      color distinto.
- [x] 1.3 Confirmar que el cálculo de horas/porcentaje en cliente y la llamada a
      `WebserviceJKMT.Ejecutar()` sobre `*_DASH_X_DES` quedan sin cambios — el diff de esta tarea
      debe tocar solo el armado de HTML de la fila, no la obtención/cálculo de datos.

## 2. Paridad de altura de headers (Horas por semana / En que se fue el tiempo)

- [x] 2.1 Medir la altura real que ocupa el título "En que se fue el tiempo" en dos líneas con el
      `font-size`/`line-height` vigente del `.card-header` de `PANEL_EN_QUE_SE_FUE_EL_TIEMPO`
      (`COD_PROCESO_SISTEMA_CONTROL 170772700`), para fijar el valor de `min-height` (ver
      design.md - Decisions).
- [x] 2.2 Agregar en `170771187-dashboardDetallexDesarrollador/form.html` el bloque CSS scoped
      `[data-nombre_control="PANEL - #PANEL_HORAS_POR_SEMANA"] .card-header,
      [data-nombre_control="PANEL - #PANEL_EN_QUE_SE_FUE_EL_TIEMPO"] .card-header { min-height:
      <valor de 2.1>; }` dentro de `@media screen and (min-width: 768px)`, con comentario inline
      fechado explicando el motivo (mismo criterio que `ba-dashboard-desarrollo-sin-scroll` en
      `abm/dashboardDesarrollo`, adaptado a header en vez de card completo — ver design.md).
- [x] 2.3 Verificar en un viewport de escritorio (≥768px) que el header de
      `PANEL_HORAS_POR_SEMANA` (`COD_PROCESO_SISTEMA_CONTROL 170772698`) y el de
      `PANEL_EN_QUE_SE_FUE_EL_TIEMPO` quedan a la misma altura visual, sin que el body de ninguno
      de los dos paneles se vea afectado.

## 3. Compilación y verificación

- [x] 3.1 Correr `compilar_y_previsualizar` sobre `abm/dashboardDetallexDesarrollador` y esperar
      `exitoso: true`.
- [x] 3.2 Releer en frío `170771187-dashboardDetallexDesarrollador/form.html` (buscando
      puntualmente `PANEL_HORAS_POR_SEMANA` y `PANEL_EN_QUE_SE_FUE_EL_TIEMPO`, no el árbol
      completo) para confirmar que el CSS de la tarea 2.2 y el HTML regenerado reflejan los
      cambios.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): actualizar/crear
      `playwright/specs/dashboardDetallexDesarrollador.spec.js` cubriendo que, para el
      desarrollador logueado, el panel "En que se fue el tiempo" renderiza al menos una fila con
      nombre, horas y porcentaje en la misma línea y una barra de progreso individual por fila (no
      una barra segmentada compartida).
- [x] 4.2 Verificación manual: con el formulario abierto en un viewport de escritorio, confirmar
      visualmente (captura o descripción explícita) que los headers de "Horas por semana" y "En que
      se fue el tiempo" quedan a la misma altura — requiere confirmación del desarrollador, ya que
      es un criterio puramente visual que Playwright no evalúa con precisión de píxeles.
