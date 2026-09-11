## 1. Control nuevo y CSS del formulario

- [x] 1.1 **(Corregido tras inspeccionar `form.json`: `helpDesk` no tiene árbol de controles para
      este bloque — todo `#articuloView` es HTML literal dentro del `TEXTO` de `HTMLBOX 1`
      (`CONTROL_FORM_1125891`). No se usa `crear_control`.)** Con `modificar_control` sobre
      `CONTROL_FORM_1125891`, insertar en su `TEXTO` el `<div id="versionNotaWrapper" class="mb-3"
      style="display:none;"></div>` vacío, como hermano de `#versionSelectorWrapper` dentro de
      `#articuloView > .row > .col-md-8` (inmediatamente después del `</div>` que cierra
      `#versionSelectorWrapper`), mismo patrón de wrapper oculto por defecto que éste. No tocar el
      resto del `TEXTO` existente.
- [x] 1.2 Modificar el control CSSBOX `CONTROL_FORM_1125890` ("CSSBOX 1", único CSSBOX del
      formulario) con `modificar_control`, agregando al final de su `TEXTO` actual el bloque
      `.articulo-info-nota-version` / `.articulo-info-nota-version-icon` /
      `.articulo-info-nota-version-body` / `.articulo-info-nota-version-title` (misma estructura que
      `.articulo-warning*`, línea ~510-549 de `form.html`), reutilizando la paleta ya existente en
      `.alert-info` (`#eff6ff`/`#bfdbfe`/`#1e40af`) en vez de un color nuevo. No tocar el resto del
      CSS existente en ese control.

## 2. Lógica en `cargarVersiones`

- [x] 2.1 Editar directamente `eventos/1125813947-FORM_SCRIPTS.js` (evento ya existente, función
      `cargarVersiones`, línea ~322): tras fijar `select.value = nroVersionActual`, buscar en el
      array `versiones` la fila con `NRO_VERSION == nroVersionActual`.
- [x] 2.2 Si esa fila tiene `NOTAS_VERSION` no nula: poblar `#versionNotaWrapper` con el recuadro
      informativo (ícono + `<strong class="articulo-info-nota-version-title">Nota de esta
      versión</strong>` + texto de la nota escapado con `escaparAtributoHtml`, siguiendo la
      estructura de `crearWarningDiv` en variante `.articulo-info-nota-version`), y mostrarlo
      (`style.display = ''`).
- [x] 2.3 Si esa fila no tiene `NOTAS_VERSION` (o no se encuentra la fila): ocultar
      `#versionNotaWrapper` (`style.display = 'none'`) y vaciar su contenido.
- [x] 2.4 No modificar `renderBadgesArticulo` (línea ~385) ni el listener de `change` de
      `#versionSelector` (línea ~461) — el re-render vía `initRouter()` ya vuelve a ejecutar
      `cargarVersiones` en cada cambio de versión, sin necesitar un handler nuevo.

## 3. Compilación y verificación

- [x] 3.1 Llamar `compilar_y_previsualizar` sobre el formulario `helpDesk` (codProceso
      `1125813947`) y esperar `exitoso: true`.
- [x] 3.2 Releer en frío `form.json`/`form.html` (buscar puntualmente `versionNotaWrapper` y
      `articulo-info-nota-version`, no listar el árbol completo) y confirmar que el control aparece
      con el `ID` y las propiedades esperadas, que el tag renderizado en `form.html` es el esperado
      (`<div id="versionNotaWrapper" ...>`), y que el bloque CSS `.articulo-info-nota-version*` quedó
      agregado dentro del `TEXTO` de `CONTROL_FORM_1125890`.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar `playwright/specs/helpDesk.spec.js` agregando casos para: (a) artículo con
      versión seleccionada que tiene `NOTAS_VERSION` → `#versionNotaWrapper` visible con el texto
      completo de la nota; (b) artículo con versión seleccionada sin `NOTAS_VERSION` →
      `#versionNotaWrapper` oculto; (c) cambiar de versión en `#versionSelector` → el contenido de
      `#versionNotaWrapper` se actualiza según la nueva versión seleccionada. Requirió agregar el
      fixture `db-scripts/helpDesk/aplicados/20260910-agregar-fixture-version-sin-nota.sql` (v5,
      Publicada, `NOTAS_VERSION` nula) ya que las 4 versiones existentes tenían todas nota; se
      actualizaron también los asserts de conteo de `<option>` y de "última Publicado" en los tests
      ya existentes que asumían v4 como la versión por defecto. 9/9 tests pasan (`npm test --
      specs/helpDesk.spec.js`).
