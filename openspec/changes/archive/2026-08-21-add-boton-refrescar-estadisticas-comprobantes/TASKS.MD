## 1. Creación del control

- [x] 1.1 Crear el control `BUTTON` "Refrescar" en el formulario `1112514029-consulta_de_comprobantes` con la tool MCP `crear_control`, usando `contenedorPadreId: 111747468` (contenedor "Estadisticas") y `columnasBootstrap: col-md-4` (un tercio de pantalla). Fijar un `ID` explícito en `propiedades` (`btnRefrescarEstadisticas`) para poder referenciarlo desde el evento. `crear_control` lo agrega al final del contenedor — la posición se corrige en la tarea 1.2.
- [x] 1.2 Reordenar el control para que quede arriba de los 3 bloques: con `modificar_control(formId, controlId, propiedades: {"ORDEN": N})`, asignar al botón nuevo el `ORDEN` que hoy tiene "Pendientes por generar" (`111747477`, `ORDEN: 0`) y correr en +1 el `ORDEN` de "Pendientes por generar" (0→1), "Pendientes por presentar" (`111747469`, 1→2) y "Mínimos requeridos por lote" (`111747473`, 2→3), sin alterar el orden relativo entre ellos.

## 2. Creación del evento

- [x] 2.1 Crear el evento `click` del control nuevo con la tool MCP `crear_evento_control`, con el cuerpo `llenarEstadisticas();` (sin modificar la función existente en `eventos/1112514029-FORM_SCRIPTS.js:54`).

## 3. Compilación y verificación

- [x] 3.1 Llamar a `compilar_y_previsualizar(1112514029)` y esperar `exitoso: true` antes de continuar.
- [x] 3.2 Revisar `form.json` (lectura fresca con `obtener_estado_formulario`) y confirmar que el nuevo control aparece dentro de `COD_PROCESO_SIST_CONTROL_PADRE: 111747468` con el `ID` `btnRefrescarEstadisticas`, `ORDEN: 0` (antes de `111747477`, `111747469` y `111747473`) y `columnasBootstrap: col-md-4`.
- [x] 3.3 Revisar `form.html` (lectura fresca) y confirmar que el control se renderiza como `<button>` con clase `col-md-4`, posicionado antes de los 3 bloques de estadísticas en el HTML, con el `onclick`/binding del evento `click` apuntando al handler creado.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): crear/actualizar `playwright/specs/consulta_de_comprobantes.spec.js` con un caso que abra el formulario, vaya al tab "Estadisticas", haga clic en "Refrescar" y verifique que los 13 valores (Generadas/Pendientes/Mínimos) siguen presentes y el formulario no recarga (no dispara `FORM_ONLOAD` de nuevo).
- [x] 4.2 Verificación manual: confirmar visualmente (captura) que el botón "Refrescar" aparece arriba de los 3 bloques de estadísticas, ocupando un tercio del ancho de pantalla, y que al hacer clic los 13 valores se actualizan sin recargar el formulario ni afectar `G_COMPROBANTES`, `G_DEVUELTOS2`, sus filtros o los botones `Btn_regenerar`/`btnRegenerarTodos`/`btnExportar`.
