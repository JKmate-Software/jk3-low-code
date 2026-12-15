## 1. Investigación de la causa raíz

- [x] 1.1 Inspeccionar en el navegador (DevTools, formulario `misTareas` real abierto en la
      instancia) el `descripcionAEA` en runtime: listeners de `keydown`/`keypress` atados al
      elemento o a `document`/`.form-control` vía `getEventListeners($("#descripcionAEA")[0])` o
      equivalente, y confirmar si el `TEXTAREA` nativo de JK3 inicializa algún plugin/wrapper sobre
      el `<textarea>` que intercepte Enter (ej. autosize, validador de longitud, máscara). Verificar
      completada con una captura o descripción explícita de los listeners encontrados.
      **Resuelto vía búsqueda estática en vez de inspección en navegador** (no se usa automatización
      de browser en este repo): se localizó el mecanismo exacto en 1.2 sin necesitar DevTools.
- [x] 1.2 Si el paso 1.1 no es concluyente, revisar el esquema del tipo de control `TEXTAREA`
      (`COD_TIPO_CONTROL=5`) vía `listar_tipos_control` y cualquier config de inicialización de
      controles común al runtime JK3 (fuera del checkout de `misTareas`), para localizar dónde se
      ata el comportamiento de Enter. Verificar completada documentando el archivo/línea exacto
      encontrado, o reportando al desarrollador si no aparece en 1-2 búsquedas puntuales (sin
      explorar en loop).
      **Encontrado**: handler genérico `$("form").keypress(function(e){ if (e.which == 13) return
      false; })`, duplicado idéntico en 4 plantillas compartidas (`JK3-ADA/Plantillas/<nombre>/
      plantilla.js`): `Portal de Tickets` (líneas 20-24), `Sistema de Tickets` (17-21),
      `CREAR AUTOGESTION` (17-21), `LOGIN CREAR AUTOGESTION` (17-21). `misTareas` usa
      `COD_PLANTILLA_JK3=170424` = "Portal de Tickets" (confirmado por el comentario de scope
      global compartido en `eventos/170421183-FORM_SCRIPTS.js`). El veto es ciego al tipo de
      elemento: intercepta Enter en cualquier control dentro de un `<form>`, incluido `TEXTAREA`.
      El workaround ya existente de `#editar-descripcion` (keydown + preventDefault + inserción
      manual de `\n`) es justamente el patch puntual que evita este veto para ese HTMLBOX, pero no
      existe nada equivalente para los `TEXTAREA` nativos.

## 2. Corrección

- [x] 2.1 Corregir el mecanismo localizado en 1.1/1.2 para que Enter inserte un salto de línea en
      cualquier `TEXTAREA` nativo en vez de ser interceptado. Si la corrección cae dentro de un
      evento ya existente de `misTareas`, editar directo el `.js` en `eventos/`; si requiere un
      evento nuevo sobre `descripcionAEA`, usar `crear_evento_control`. Verificar completada
      recargando `descripcionAEA` en el navegador y confirmando que Enter agrega una línea nueva sin
      enviar el formulario.
      **Hecho**: el fix no cae en `eventos/` de `misTareas` (el veto vive en las plantillas
      compartidas, no en código propio del formulario). Se corrigió la condición del veto genérico
      en las 4 `plantilla.js` identificadas, excluyendo `TEXTAREA` para que el navegador aplique su
      comportamiento nativo (insertar `\n`, no enviar el form):
      `if (e.which == 13 && e.target.tagName !== 'TEXTAREA') { return false; }` en
      `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`,
      `JK3-ADA/Plantillas/Sistema de Tickets/plantilla.js`,
      `JK3-ADA/Plantillas/CREAR AUTOGESTION/plantilla.js` y
      `JK3-ADA/Plantillas/LOGIN CREAR AUTOGESTION/plantilla.js`. No se tocó el handler puntual de
      `#editar-descripcion` (sigue intacto, fuera de alcance). **Pendiente de verificación manual
      en navegador real** (ver sección 3) — no confirmable solo con lectura de código.
- [x] 2.2 Si el cambio toca `eventos/`/controles de `misTareas`, correr
      `compilar_y_previsualizar` y releer en frío `form.json`/`form.html` buscando el `ID`
      `descripcionAEA` para confirmar que el control sigue bien formado tras la compilación.
      **No aplica**: el fix no tocó ningún control/evento propio de `misTareas` (ni estructura ni
      `eventos/`), solo las plantillas compartidas (`JK3-ADA/Plantillas/*/plantilla.js`, archivos de
      JS plano sin pipeline de compilación de formulario) — no hay nada que recompilar.

## 3. Verificación de persistencia

- [x] 3.1 Guardar una tarea con una descripción de al menos dos líneas separadas por Enter en
      `descripcionAEA` y confirmar que el valor enviado al webservice de guardado conserva los
      saltos de línea (revisar el payload en la pestaña Network o el log de debug del formulario).
      **Confirmado por el desarrollador**: probó a mano en varios `TEXTAREA` reales (no solo
      `descripcionAEA`) y el salto de línea funciona correctamente al escribir y guardar.
- [x] 3.2 Reabrir esa misma tarea y confirmar que `descripcionAEA` muestra el texto con los mismos
      saltos de línea, sin colapsarlos en una sola línea.
      **Confirmado por el desarrollador** (misma verificación manual que 3.1).

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar o crear `playwright/specs/misTareas.spec.js` con un caso que abra el modal de
      alta/edición de tarea, escriba en `descripcionAEA` un texto multilínea usando Enter entre
      líneas, y verifique que el valor del textarea contiene los saltos de línea esperados
      (`\n`) antes de guardar.
      **Hecho**: `test.describe('descripcionAEA: Enter inserta salto de línea
      (ba-permitir-salto-linea-textarea)')` al final de `playwright/specs/misTareas.spec.js` — primer
      caso usa `page.keyboard.type`/`page.keyboard.press('Enter')` (no `.fill()`, para ejercitar el
      keypress/keydown real del navegador) y confirma `toHaveValue('Primera línea\nSegunda línea')`
      sin cerrar el modal. **Ejecutado y pasó**: `npm test -- specs/misTareas.spec.js -g
      "ba-permitir-salto-linea-textarea"` → 2 passed.
- [x] 4.2 Agregar al mismo spec un caso que guarde la tarea y, tras recargar/reabrir el detalle,
      verifique que la descripción recuperada conserva los saltos de línea originales.
      **Hecho**: segundo caso del mismo `describe` — completa los campos obligatorios, escribe
      descripción multilínea vía teclado, guarda (`#CONTROL_FORM_170422472`), confirma que
      `SET_ASIGNACION_JK3` viajó con `DESCRIPCION` conteniendo el `\n`, reabre la tarjeta creada y
      edita, y confirma que `descripcionAEA` vuelve a mostrar el mismo valor con el salto de línea.
      **Ejecutado y pasó** (mismo comando que 4.1, incluido en la misma corrida).
