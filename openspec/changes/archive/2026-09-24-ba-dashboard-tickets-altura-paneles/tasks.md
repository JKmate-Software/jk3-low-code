## 1. Panel "Actividad reciente": altura natural

- [x] 1.1 Con la tool MCP `modificar_control`, quitar la clase `h-100` de `CONTROL_FORM_17042128`
      (panel "Actividad reciente") en `170421174-dashboardTicketsInterno`, y verificar en
      `form.json` (lectura fresca tras compilar) que `CLASE` ya no incluye `h-100`.
- [x] 1.2 Ejecutar `compilar_y_previsualizar` para el formulario y confirmar `exitoso: true` antes
      de seguir con la siguiente sección.

## 2. Sincronización dinámica de "Pendientes por responsable"

- [x] 2.1 Con la tool MCP `modificar_control`, quitar el `style="max-height:21rem;overflow:auto;"`
      en línea del div `#pendientes-responsable-lista` dentro de `CONTROL_FORM_17042134` (dejar el
      div sin altura fija; el `overflow-y`/altura se aplican por JS), y verificar en `form.json`
      (lectura fresca) que el `TEXTO` del control ya no trae el estilo en línea.
- [x] 2.2 En `eventos/170421174-FORM_SCRIPTS.js`, agregar la función `sincronizarAlturaPaneles()`
      (camelCase, declarada junto a `cargarActividadReciente`/`pendientesPorResponsable`, sin
      lógica de negocio en el evento que la dispara) que: mida `CONTROL_FORM_17042128` con jQuery
      (`.outerHeight()`), la aplique como `max-height` + `overflow-y: auto` a
      `#pendientes-responsable-lista` vía jQuery (`document.getElementById`/`querySelector`
      prohibido), y verifique primero que `#actividad-reciente-lista` ya tiene contenido pintado
      (según el riesgo de orden de llegada de `design.md`) antes de medir.
- [x] 2.3 Invocar `sincronizarAlturaPaneles()` al final de `pendientesPorResponsable` (tras pintar
      los datos) y enganchar un listener de `resize` de ventana con debounce (~150-200ms) que
      vuelva a invocarla; agregar el listener en `170421174-FORM_ONLOAD.js` si el `onLoad` es el
      lugar habitual para engancharlo, o junto a la función si `FORM_SCRIPTS.js` ya administra
      listeners globales.
- [x] 2.4 Ejecutar `compilar_y_previsualizar` y confirmar `exitoso: true`.
- [x] 2.5 Con una lectura fresca de `form.html`, confirmar que `CONTROL_FORM_17042128` no trae la
      clase `h-100` y que `#pendientes-responsable-lista` no trae `max-height:21rem` en línea.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Crear/actualizar `playwright/specs/dashboardTicketsInterno.spec.js` con un caso que abra
      el dashboard, espere a que ambos paneles pinten datos, y compare (vía
      `page.evaluate`/`boundingBox`) que la altura final de `#pendientes-responsable-lista` (o su
      contenedor) sea igual (con tolerancia mínima de redondeo) a la altura final de
      `CONTROL_FORM_17042128`.
- [x] 3.2 Sumar un caso que fuerce (con datos de prueba o mock del webservice, si el harness de
      Playwright del repo lo permite) un escenario con pocos pendientes y verifique, vía
      `getComputedStyle`, que `#pendientes-responsable-lista` no tiene scroll activo
      (`scrollHeight <= clientHeight`).
- [x] 3.3 Sumar un caso equivalente con muchos pendientes (o forzando una altura de "Actividad
      reciente" chica) que verifique que sí aparece scroll interno
      (`scrollHeight > clientHeight`) sin que cambie la altura del contenedor.

## 4. Verificación manual

- [x] 4.1 En desktop, con datos reales de "Actividad reciente" más bajos que "Pendientes por
      responsable", confirmar visualmente (captura) que "Actividad reciente" no deja espacio en
      blanco al final y que ambos paneles quedan alineados sin huecos internos — pedir
      confirmación del desarrollador con la captura.
- [x] 4.2 Redimensionar la ventana del navegador con ambos paneles ya pintados y confirmar
      visualmente que la sincronización de altura se reajusta correctamente (sin salto brusco ni
      desincronización) — pedir confirmación del desarrollador.
