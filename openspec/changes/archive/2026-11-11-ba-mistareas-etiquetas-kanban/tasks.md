## 1. Selector de etiqueta: panel + badge de color

- [x] 1.1 Crear un control `PANEL` (`crear_control`, `COD_TIPO_CONTROL` 11, `CLASE: "panel-sin-header"`)
      como hijo de `modal-select-etiqueta` (`COD_PROCESO_SISTEMA_CONTROL` 170772682), y verificar
      con una lectura fresca de `form.json` que el nuevo control existe con esa clase y ese padre.
- [x] 1.2 Reubicar `grillaSelEtiqueta` (170772683) como hijo del panel creado en 1.1 con
      `mover_control`, y verificar en `form.json` que su `COD_PROCESO_SIST_CONTROL_PADRE` apunta al
      nuevo panel.
- [x] 1.3 Crear el evento `onPintarCelda` de la columna `NOMBRE` de `grillaSelEtiqueta`
      (`crear_evento_columna_grilla`) que arme `'badge ' + (COLOR de la fila ? 'badge-' + COLOR :
      '')` sobre el valor de la columna (mismo criterio que `renderizarEtiquetasPersonales`,
      `170421183-FORM_SCRIPTS.js:3116`), terminando con `return valor;` (convención JK3: el handler
      recibe `columna`/`valor` implícitos). Verificar llamando `compilar_y_previsualizar` y
      revisando en `form.html` que la columna `NOMBRE` de esa grilla renderiza el `<span
      class="badge ...">` esperado.

## 2. Kanban-card: reubicar y restilar la etiqueta

- [x] 2.1 En la función de render de `kanban-card` (`170421183-FORM_SCRIPTS.js`, línea ~900), quitar
      el `<span class="badge badge-etiqueta-kanban ...">` de la fila de cabecera.
- [x] 2.2 En el bloque condicionado por `mostrarFechaCompromiso` (líneas ~925-930 del mismo archivo),
      agregar, debajo de la fecha de compromiso y solo si `tarea.ETIQUETA_NOMBRE` está presente, una
      fila con `<div class="icon-tag"></div>` + `<span class="text-<ETIQUETA_COLOR>">` con el
      nombre de la etiqueta, ambos (ícono y texto) con el color de `ETIQUETA_COLOR` (reusar la clase
      `text-<color>` ya definida por la capability `etiquetas-personales-usuario` — no crear CSS
      nuevo). Verificar en el navegador (ver sección de testing) que la card muestra fecha arriba y
      etiqueta debajo, sin romper el resto de la columna (prioridad, otros campos).
- [x] 2.3 Confirmar que una tarea sin `ETIQUETA_NOMBRE` no deja ningún espacio/fila vacía reservada
      en esa columna.

## 3. Detalle y edición: verificar y, si corresponde, corregir consistencia de la etiqueta

- [x] 3.1 Reproducir manualmente (ver "Testing con Claude in Chrome"): abrir el detalle de una tarea
      con etiqueta A, confirmar que `#etiqueta-ticket` muestra la etiqueta A; sin recargar, abrir el
      detalle de otra tarea con etiqueta B (o sin etiqueta) y confirmar que `#etiqueta-ticket`
      cambia en consecuencia. Documentar el resultado (reproduce o no reproduce) antes de tocar
      código — `verDetalleTarea` (línea ~652-770) ya recalcula ambos bloques por tarea a simple
      lectura, así que puede que el bug ya esté resuelto.
      → Verificado por el desarrollador: no reproduce, funciona correctamente.
- [x] 3.2 Repetir el mismo caso para la precarga de `#txtEtiquetaAEA` en el modal de edición
      (`abrirModalEdicion`), abierto desde el detalle de una tarea con `COD_ETIQUETAS_PERSONALES`
      asignado.
      → Verificado por el desarrollador: no reproduce, funciona correctamente.
- [x] 3.3 Si 3.1 y/o 3.2 reproducen el bug, localizar la causa real (ej. un flujo de apertura
      alternativo que no pasa por `verDetalleTarea`, un remanente de valor no limpiado) y corregirla
      editando directamente el `.js` del evento ya existente correspondiente. Si no reproducen,
      dejar constancia de que el comportamiento ya cumple los requirements de `specs/` sin cambios
      de código.
      → No reproducen (confirmado por el desarrollador): sin cambios de código, `verDetalleTarea` ya
      cumple los requirements de `specs/` para detalle y edición.

## 4. Compilación y verificación final

- [x] 4.1 Llamar `compilar_y_previsualizar` sobre `abm/misTareas` una vez aplicados los cambios
      estructurales de la sección 1, esperar `exitoso: true`, y releer en frío `form.json`/
      `form.html` (buscando los IDs puntuales tocados) para confirmar panel, grilla reubicada y
      badge de columna.

## Testing automatizado (Playwright)

- [x] Crear/actualizar `playwright/specs/misTareas.spec.js` (o el spec existente de este formulario,
      si ya hay uno) cubriendo:
  - Abrir `#modal-select-etiqueta` y confirmar que `grillaSelEtiqueta` queda dentro de un elemento
    `panel-sin-header`, y que la columna `NOMBRE` renderiza un `badge` (con o sin `badge-<color>`
    según la fila).
  - En la kanban-card de una tarea con etiqueta: confirmar que la fila de cabecera ya no incluye la
    etiqueta, y que aparece debajo de la fecha de compromiso con clase `text-<color>` + el ícono
    `icon-tag`.
  - Abrir detalle de dos tareas distintas (con etiquetas distintas) en la misma sesión y confirmar
    que `#etiqueta-ticket` cambia correctamente entre una y otra.
  - Abrir edición desde el detalle de una tarea con etiqueta asignada y confirmar que
    `#txtEtiquetaAEA` viene precargado.

## Testing con Claude in Chrome

- [x] Ejercitar manualmente contra la instancia local los 4 casos de arriba (selector, kanban-card,
      detalle, edición) antes de fijarlos en el spec de Playwright, usando al menos dos tareas con
      etiquetas de colores distintos para detectar cualquier mezcla entre tarjetas/modales.
      → Ejercitado por el desarrollador directamente en la instancia (no vía Claude in Chrome, por
      regla del repo): detalle/edición OK; kanban-card detectó y se corrigió el problema de
      truncado con etiquetas largas (ver sección 2).

## Verificación manual

- [x] Captura o descripción explícita del desarrollador confirmando el layout visual final de la
      kanban-card (fecha + etiqueta apiladas, sin solapar con el badge de prioridad ni con el resto
      de la card) — layout/visual, no cubierto por Playwright.
      → Confirmado explícitamente por el desarrollador tras aplicar el fix de truncado
      (min-width:0 + flex-shrink:0): layout correcto.
