## 1. Creación del contenedor de paneles

- [ ] 1.1 Crear un control `DIV` nuevo en el formulario `1112514029-consulta_de_comprobantes` con la tool MCP `crear_control`, usando `contenedorPadreId: 111747468` (contenedor "Estadisticas") y `columnasBootstrap: col-md-12`. Fijar un `ID` explícito en `propiedades` (`divPanelesEstadisticas`) para poder referenciarlo. `crear_control` lo agrega al final del contenedor — el orden se corrige en la tarea 1.2.
- [ ] 1.2 Con `modificar_control(formId, controlId, propiedades: {"ORDEN": N})`, asignar a `divPanelesEstadisticas` un `ORDEN` posterior al del botón `btnRefrescarEstadisticas` (`ORDEN: 0`), de forma que quede como segundo hijo directo de `111747468`.

## 2. Reubicación de los paneles existentes

- [ ] 2.1 Con `modificar_control(formId, 111747477, propiedades: {"COD_PROCESO_SIST_CONTROL_PADRE": <id de divPanelesEstadisticas>, "ORDEN": 1})`, mover el panel "Pendientes por generar" al nuevo contenedor, conservando `RESPONSIVE: col-md-4`.
- [ ] 2.2 Con `modificar_control(formId, 111747469, propiedades: {"COD_PROCESO_SIST_CONTROL_PADRE": <id de divPanelesEstadisticas>, "ORDEN": 2})`, mover el panel "Pendientes por presentar" al nuevo contenedor, conservando `RESPONSIVE: col-md-4`.
- [ ] 2.3 Con `modificar_control(formId, 111747473, propiedades: {"COD_PROCESO_SIST_CONTROL_PADRE": <id de divPanelesEstadisticas>, "ORDEN": 3})`, mover el panel "Mínimos requeridos por lote" al nuevo contenedor, conservando `RESPONSIVE: col-md-4`.

## 3. Compilación y verificación

- [ ] 3.1 Llamar a `compilar_y_previsualizar(1112514029)` y esperar `exitoso: true` antes de continuar.
- [ ] 3.2 Revisar `form.json` (lectura fresca con `obtener_estado_formulario`) y confirmar que `divPanelesEstadisticas` es hijo de `111747468` con `columnasBootstrap: col-md-12`, que los controles `111747477`, `111747469` y `111747473` son ahora hijos de `divPanelesEstadisticas` (en ese orden) conservando `col-md-4`, y que `btnRefrescarEstadisticas` sigue como hijo directo de `111747468` sin cambios.
- [ ] 3.3 Revisar `form.html` (lectura fresca) y confirmar que los 3 paneles se renderizan en una misma fila Bootstrap, alineados entre sí, y que esa fila aparece completa debajo del botón "Refrescar" (ningún panel comparte fila con el botón).

## 4. Testing

- [ ] 4.1 Testing automatizado (Playwright): actualizar `playwright/specs/consulta_de_comprobantes.spec.js` con una verificación de que, en el tab "Estadisticas", los 3 contenedores de paneles ("Pendientes por generar", "Pendientes por presentar", "Mínimos requeridos por lote") comparten la misma coordenada vertical (mismo `boundingBox().y`, o `y` similar dentro de un margen de tolerancia) y que esa coordenada está por debajo de la del botón "Refrescar".
- [ ] 4.2 Verificación manual: confirmar visualmente (captura) que los 3 paneles quedan alineados en una misma fila, completamente debajo del botón "Refrescar", sin superposición ni espacio vacío inesperado, y que el resto del tab "Estadisticas" (valores, botón) no cambió su comportamiento.
