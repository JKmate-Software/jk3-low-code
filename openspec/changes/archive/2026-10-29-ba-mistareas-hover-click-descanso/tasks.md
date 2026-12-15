## 1. Hover: color de borde propio en vez de azul fijo

- [x] 1.1 En `eventos/170421183-FORM_SCRIPTS.js` (`construirTarea()`), agregar la variable CSS
      `--color-card` al `style` inline del `.card-body` junto al `border-left` existente, con el
      mismo valor de color (prioridad o `#888888` si es descanso activo). En la propiedad `TEXTO`
      del control `CONTROL_FORM_17042365` (HTMLBOX del tablero), modificar la regla
      `.kanban-card > .card-body:hover` para que en vez de forzar `border: 3px solid #7A9EEB
      !important` use `border: 3px solid var(--color-card, #7A9EEB)` -- mantiene el mismo efecto
      visual de "borde completo de 3px al pasar el mouse" que ya existía, solo cambia el color fijo
      por el propio de la tarea. Usar la tool MCP `modificar_control` (propiedad `TEXTO`) pasando el
      bloque `<style>` completo con la regla corregida — nunca editar `form.html` a mano (es de solo
      lectura). No borrar la regla vieja de un tirón: dejarla comentada con fecha + desarrollador
      antes de la nueva, según convención del repo. Verificar completado revisando que
      `modificar_control` devuelva éxito.
- [x] 1.2 Correr `compilar_y_previsualizar` y, con una lectura fresca de `form.json`/`form.html`,
      confirmar que la regla `.kanban-card > .card-body:hover` ya no incluye `#7A9EEB` ni
      `!important` sobre el color de borde (usa `var(--color-card, #7A9EEB)` en su lugar, manteniendo
      `cursor: pointer` y el borde completo de 3px).

## 2. Click en card de descanso no abre detalle

- [x] 2.1 En `eventos/170421183-FORM_ONLOAD.js`, modificar el handler
      `$(document).on('click', '.kanban-card', function () { ... })` (líneas 70-73) para resolver
      la tarea asociada al `data-id` de la card contra `window.tareasMap` (mismo patrón de lookup
      que ya usa `verDetalleTarea()`: `tareasMap[claveStr]` con fallback a
      `Object.values(tareasMap).find(...)`) y omitir la llamada a `verDetalleTarea()` cuando esa
      tarea tenga `ES_DESCANSO === 1` o `=== true` **y** el descanso no sea compartido (no hay
      ninguna otra entrada en `window.tareasMap` con el mismo `COD_ASIGNACION_JK3`, ver
      `claveTarea()` en `eventos/170421183-FORM_SCRIPTS.js`) -- un descanso compartido sigue
      abriendo el detalle sin cambios (misTareas/tarjetas-descanso-compartido). Es edición directa
      de un evento ya existente (no requiere `crear_evento_*`). Verificar completado releyendo el
      archivo `.js` guardado.
- [x] 2.2 Correr `compilar_y_previsualizar` tras el cambio del punto 2.1 (o repetir si ya se
      compiló) y confirmar con lectura fresca de `form.html` que el bundle de JS de
      `FORM_ONLOAD` incluye el guard de `ES_DESCANSO` + "no compartido" antes de `verDetalleTarea()`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Agregar/actualizar `playwright/specs/misTareas.spec.js` con un caso que haga hover sobre
      una card de tarea con color de prioridad conocido y verifique (vía `getComputedStyle` o el
      estilo inline resultante) que el borde conserva ese color durante el hover, no `#7A9EEB`.
- [x] 3.2 Agregar/actualizar el mismo spec con un caso que haga click sobre una card de descanso NO
      compartido (`ES_DESCANSO` verdadero, único en `window.tareasMap` para ese
      `COD_ASIGNACION_JK3`) y verifique que no se abre el detalle de tarea (modal/pantalla de
      detalle no visible), y otro caso que haga click sobre una card de tarea normal y verifique que
      el detalle sí se abre (regresión del comportamiento existente). El caso de descanso
      COMPARTIDO ya está cubierto por el test existente "click en el detalle de una tarjeta de
      descanso compartido..." (ba-fix-tarjetas-descanso-compartido-mis-tareas) -- no duplicar, solo
      confirmar que sigue pasando sin cambios.

## 4. Verificación manual

- [x] 4.1 Pedir al desarrollador confirmar visualmente (captura o descripción) que el hover sobre
      cards de distintos colores de prioridad y sobre una card de descanso activo mantiene el
      color esperado, y que el click en una card de descanso no abre ningún detalle mientras que
      el click en una card normal sí lo abre. Confirmado por el desarrollador: "confirmo quedo
      todo perfecto".
