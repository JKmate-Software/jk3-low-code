## 1. Creación del control

- [x] 1.1 Crear el control `BUTTON` "Refrescar" en el formulario `1112514029-consulta_de_comprobantes` con la tool MCP `crear_control`, usando `contenedorPadreId: 11125890` (contenedor "Devueltos") y `columnasBootstrap: col-md-4` (un tercio de pantalla). Fijar un `ID` explícito en `propiedades` (ej. `btnRefrescarDevueltos`) para poder referenciarlo desde el evento. `crear_control` lo agrega al final del contenedor — la posición se corrige en la tarea 1.2.
- [x] 1.2 Reordenar el control para que quede arriba de `G_DEVUELTOS2`: con `modificar_control(formId, controlId, propiedades: {"ORDEN": N})`, asignar al botón nuevo el `ORDEN` que hoy tiene `G_DEVUELTOS2` (2) y correr en +1 el `ORDEN` de `G_DEVUELTOS2` (2→3), `Btn_regenerar` (3→4), `btnRegenerarTodos` (4→5), `btnExportar` (5→6), `btnPonerFechaDia` (6→7) y `btnDesvincularComp` (7→8), sin alterar el orden relativo entre ellos ni el de `CONTROL_FORM_11125893` (encabezado, `ORDEN: 1`, queda igual).

## 2. Creación del evento

- [x] 2.1 Crear el evento `click` del control nuevo con la tool MCP `crear_evento_control`, con el cuerpo `llenarDevueltos();` (sin modificar la función existente en `eventos/1112514029-FORM_SCRIPTS.js`).

## 3. Compilación y verificación

- [x] 3.1 Llamar a `compilar_y_previsualizar(1112514029)` y esperar `exitoso: true` antes de continuar.
- [x] 3.2 Revisar `form.json` (lectura fresca) y confirmar que el nuevo control aparece dentro de `COD_PROCESO_SIST_CONTROL_PADRE: 11125890` con el `ID` esperado, `ORDEN` inmediatamente antes que `G_DEVUELTOS2`, y `columnasBootstrap: col-md-4`.
- [x] 3.3 Revisar `form.html` (lectura fresca) y confirmar que el control se renderiza como `<button>` con clase `col-md-4`, posicionado antes que la grilla `G_DEVUELTOS2` en el HTML, y con el `onclick`/binding del evento `click` apuntando al handler creado.

## 4. Verificación manual

- [x] 4.1 En el formulario, confirmar visualmente que el botón "Refrescar" aparece arriba de la grilla de devueltos, ocupando un tercio del ancho de pantalla.
- [x] 4.2 Con la grilla de devueltos cargada, hacer clic en "Refrescar" y confirmar que `G_DEVUELTOS2` se repuebla con los datos actuales de `WS_PROC_GET_COMPROB_DEVUELTOS_SRI`, sin recargar el formulario.
- [x] 4.3 Confirmar que la grilla principal (`G_COMPROBANTES`), las estadísticas y el comportamiento de `Btn_regenerar`, `btnRegenerarTodos` y `btnExportar` no cambian al usar el botón nuevo.
