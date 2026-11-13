## 1. Base de datos (DESARROLLO, vía `jkmate-apply` con confirmación del programador)

- [ ] 1.1 Crear `PRV_DUPLICAR_ARTICULO_TABLA` con `db-scripts/articulos/pendientes/PRV_DUPLICAR_ARTICULO_TABLA.sql` (SP nuevo, sin rollback: el `DROP` inverso está en el encabezado). Verificar que existe en `RDB$PROCEDURES` y que la tabla inexistente `PROVEEDORES_ARTICULOS` devuelve `CANTIDAD = 0` sin error (`EXECUTE PROCEDURE PRV_DUPLICAR_ARTICULO_TABLA('PROVEEDORES_ARTICULOS', 'HOAD', 'X', NULL, NULL, NULL, NULL)` en una transacción que se descarta).
- [ ] 1.2 Crear `PROC_DUPLICAR_ARTICULOS` con `db-scripts/articulos/pendientes/PROC_DUPLICAR_ARTICULOS.sql` (SP nuevo en DESARROLLO). Verificar que existe en `RDB$PROCEDURES` con salidas `RESULTADO`, `MENSAJE_ERROR`, `COD_ARTICULO`, `CANTIDAD`.
- [ ] 1.3 Probar las validaciones con `SELECT * FROM PROC_DUPLICAR_ARTICULOS(...)` sobre artículos reales de DESARROLLO: origen inexistente, código vacío, código existente (`CAMARAF`), descripción vacía, código de 51 caracteres. Verificar `RESULTADO = 0` con el mensaje de cada caso y que `ARTICULOS` no cambió.
- [ ] 1.4 Probar la duplicación de `HOAD` (9 filas en `DET_LISTAS_PRECIOS_ARTICULOS`, 1 en `ARTICULOS_TIPOS_ALICUOTAS`) con código nuevo `HOAD-DUP-6804` y descripción `O'Higgins prueba 6804`. Verificar `RESULTADO = 1`, el artículo nuevo con esa descripción y `FECHA_BAJA`/`CODIGO_BARRA` en NULL, igual cantidad de filas que el origen en las tablas satélite y `COD_DET_LISTA_PRECIO_ARTICULO` nuevos. Después borrar el artículo de prueba y sus filas satélite (o hacer la prueba en una transacción que se descarta).
- [ ] 1.5 Probar la atomicidad: repetir 1.4 forzando un error en una tabla satélite (p. ej. una transacción de prueba con una fila destino ya insertada que provoque PK duplicada) y verificar `RESULTADO = 0`, `MENSAJE_ERROR` con el nombre de la tabla y que no quedó ni el artículo nuevo ni filas satélite.

## 2. Webservice y dependencias

- [ ] 2.1 Registrar y linkear el webservice `PROC_DUPLICAR_ARTICULOS` al formulario 1111111731 con `crear_webservice_desde_procedure`. Verificar con `consultar_parametros_webservice` los nombres reales de los parámetros (`COD_ARTICULO_ORIG`, `COD_ARTICULO_NUEVO`, `PDESC_ARTICULO_NUEVO`) y que figura en `dependencias/dependencias.json`.

## 3. Estructura del formulario (tools MCP)

- [ ] 3.1 Con `crear_control`, crear un DIV (tipo 10) hijo directo del formulario, `RESPONSIVE` `col-md-12`, con `ORDEN` 0 (antes de `CONTROL_FORM_100012712`). Si no queda primero, ajustarlo con `mover_control`.
- [ ] 3.2 Con `crear_control`, crear dentro de ese DIV el BUTTON (tipo 25) `BTN_DUPLICAR_ARTICULO`, título "Duplicar Artículo", `RESPONSIVE` `col-12 col-md-3 ml-auto`.
- [ ] 3.3 Con `crear_control`, crear la MODAL (tipo 33) `MODAL_DUPLICAR` (título "Duplicar artículo") con: INPUT TEXT (tipo 1) `txtDupCodigo` "Nuevo código" (LONGITUD 50, `col-md-6`), INPUT TEXT `txtDupDescripcion` "Nueva descripción" (LONGITUD 100, `col-md-6`), BUTTON `BTN_DUP_CANCELAR` "Cancelar" y BUTTON `BTN_DUP_ACEPTAR` "Aceptar". Ninguno con `CAMPO`.
- [ ] 3.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío en `form.json`/`form.html`, buscando cada `ID` nuevo, que existen con su padre, `ORDEN` y `RESPONSIVE`, y que la fila nueva queda antes del primer DIV actual.

## 4. Eventos

- [ ] 4.1 En `eventos/1111111731-FORM_SCRIPTS.js` (evento existente: escribir el código completo y releerlo en frío contra el original), agregar al final las funciones `actualizarBotonDuplicar()` (muestra `BTN_DUPLICAR_ARTICULO` solo con `ABMForm.estado == "1"`), `abrirModalDuplicar()` (limpia los campos, pone "Duplicar artículo " + código actual en el título y abre `MODAL_DUPLICAR`) y `aceptarDuplicar()` (valida vacíos con `BSAlert`; llama `WebserviceJKMT.Ejecutar("PROC_DUPLICAR_ARTICULOS", ...)`; con `RESULTADO == 1` cierra la modal y abre el nuevo con `$('#clave-abm').val(cod)`, `$('#estado-abm').val(ABMEstadoEditando)`, `$('#browser-abm').submit()`; si no, `BSAlert(MENSAJE_ERROR)` y deja la modal abierta). Verificar que el archivo conserva todo el código previo.
- [ ] 4.2 En `eventos/1111111731-FORM_ONLOADRECORD.js` (existente, mismo procedimiento), agregar al final la llamada a `actualizarBotonDuplicar();`. Verificar que no se perdió código.
- [ ] 4.3 Con `crear_evento_control`, crear el evento `click` (cod_tipo_evento 2, admitido para tipo 25 en `relaciones_controles`) de `BTN_DUPLICAR_ARTICULO` → `abrirModalDuplicar();`, de `BTN_DUP_ACEPTAR` → `aceptarDuplicar();` y de `BTN_DUP_CANCELAR` → cierra `MODAL_DUPLICAR`.
- [ ] 4.4 `compilar_y_previsualizar` (`exitoso: true`) y verificar en frío en `form.html` que los handlers y las funciones nuevas están presentes.

## 5. Prueba funcional

- [ ] 5.1 Testing automatizado (Playwright): el formulario `articulos` (1111111731) ya está en `playwright/formularios.json`; correr el smoke genérico con `npm test -- -g "articulos"` y verificar que pasa (solo confirma que el formulario abre y responde).
- [ ] 5.2 Testing con Claude in Chrome sobre DESARROLLO: abrir `HOAD` y verificar el botón arriba a la derecha; abrir la modal, aceptar vacío (alerta, sin llamada), aceptar con código existente `CAMARAF` (alerta con `MENSAJE_ERROR`, modal abierta) y con un código libre (el formulario abre el artículo nuevo en edición). Verificar que en alta (Nuevo) el botón no se ve. Después borrar el artículo de prueba.
- [ ] 5.3 Verificación manual (layout): el desarrollador confirma, con captura, que el botón queda alineado a la derecha en la primera fila en escritorio y en ancho de celular, y que el duplicar nativo sigue funcionando como antes.
