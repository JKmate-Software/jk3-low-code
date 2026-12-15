## 1. Respaldo previo del procedure (antes de tocar nada)

- [x] 1.1 Extraer el cuerpo actual de `PROC_GET_ASIENTO_PROX_CODIGO` byte-exacto con `isql -ch ISO8859_1 -x` y guardarlo en `db-scripts/ingreso_asientos/rollback/proc-get-asiento-prox-codigo-rollback.sql`, en latin-1. Hacerlo ANTES de escribir el pendiente: una vez que el `ALTER` corrió, el cuerpo viejo no se recupera.
- [x] 1.2 Verificar que el archivo de rollback contiene el `SELECT MAX(CODIGO) FROM ASIENTOS_MODELOS` original y que su `ALTER PROCEDURE` es ejecutable tal cual.

## 2. Procedure PROC_GET_ASIENTO_PROX_CODIGO

- [x] 2.1 Escribir el script `ALTER PROCEDURE PROC_GET_ASIENTO_PROX_CODIGO` en `db-scripts/ingreso_asientos/pendientes/alter-proc-get-asiento-prox-codigo.sql`: agrega los parámetros de entrada `P_COD_DATO_EJERCICIO INTEGER` y `P_COD_EMPRESA INTEGER`, cambia la consulta a `SELECT MAX(CODIGO) FROM ASIENTOS WHERE COD_DATO_EJERCICIO = :P_COD_DATO_EJERCICIO AND COD_EMPRESA = :P_COD_EMPRESA`, y conserva los campos de salida `ULTIMO` y `PROXIMO` junto con el `COALESCE(:ULTIMO, 0)` que ya resuelve el caso "sin asientos" devolviendo 1. Incluir en el encabezado del script el comentario `Nombre` / `Descripción` / `Última modificación` que pide `firebird-conventions`.
- [x] 2.2 Pedir confirmación explícita del desarrollador antes de ejecutar el script. No ejecutarlo por iniciativa propia.
- [x] 2.3 Una vez confirmado y ejecutado, mover el script a `db-scripts/ingreso_asientos/aplicados/` con prefijo de fecha (`AAAAMMDD-alter-proc-get-asiento-prox-codigo.sql`). El archivo de `rollback/` se queda donde está.
- [x] 2.4 Verificar contra la base que `PROC_GET_ASIENTO_PROX_CODIGO(30, 5)` devuelve `PROXIMO = 519244` (el `MAX(CODIGO) + 1` vigente al 2026-09-22; el 519243 del change ya fue consumido) y que un par ejercicio/empresa sin asientos devuelve `PROXIMO = 1`.

## 3. Webservice getProximoCodigoAsiento

- [x] 3.1 Agregar los dos parámetros de entrada al webservice `getProximoCodigoAsiento` (`COD_METODO_WEBSERVICE` 1008452) con `agregar_parametro_webservice`, en MAYÚSCULAS y con tipo `Integer`.
- [x] 3.2 Ajustar el `SSQL` del webservice con `modificar_webservice` para que pase ambos parámetros al procedure, en lugar del `SELECT * FROM PROC_GET_ASIENTO_PROX_CODIGO` sin argumentos actual.
- [x] 3.3 Confirmar con `consultar_parametros_webservice` el nombre exacto con que quedaron registrados los parámetros, y usar ESE nombre en el JS. No asumir que coincide con el de la firma del procedure (`jk3-javascript-conventions` documenta el caso real de `P_COD_SCRIPT` vs `COD_SCRIPT`).

## 4. JavaScript del formulario

- [x] 4.1 Reescribir `generarProxCodigo()` en `eventos/1002011628-FORM_SCRIPTS.js`: lee `$("#ejercicio").val()` y `$("#empresa").val()`, y si alguno está vacío limpia `$("#codigo_asiento")` y retorna sin llamar al webservice. Con ambos valores, invoca `WebserviceJKMT.Ejecutar("getProximoCodigoAsiento", {...})` pasándolos con los nombres confirmados en 3.3, chequea que el array de resultados no esté vacío antes de indexar `resultados[0]`, y reemplaza el `alert(error)` del callback de error por `BSAlert` según `jk3-javascript-conventions`.
- [x] 4.2 Crear el evento del control `ejercicio` (100202290) con `crear_evento_control`, llamando a `generarProxCodigo()`. CORRECCIÓN (2026-09-22): NO es `CHANGE` sino **`onSelectItem`** (`COD_TIPO_EVENTO` 24). `ejercicio` es un SELECTDATASET (`COD_TIPO_CONTROL` 17 = SelectAJAX/cJKSelect) y `relaciones_controles` del catálogo de eventos no admite `change` para ese tipo: el evento se registra igual pero NUNCA dispara — por eso en la primera prueba el código no se sugería. El `change` quedó neutralizado con un comentario (no hay tool MCP para borrar un evento).
- [x] 4.3 Crear el evento del control `empresa` (100202289) con `crear_evento_control`, llamando a `generarProxCodigo()`. CORRECCIÓN (2026-09-22): `onSelectItem` (24), no `CHANGE` — mismo motivo que 4.2.
- [x] 4.4 Editar `eventos/1002011628-FORM_ONLOADRECORD.js`: quitar del camino de alta la llamada a `getProximoCodigoAsiento` (ahora la disparan los combos) y la llamada a `getMaxCodAsiento` que llenaba `$("#asiento")`. CORRECCIÓN acordada con el desarrollador (2026-09-22): la rama de edición pasa a mostrar `row.coD_ASIENTO`, no `row.codigo`. `row.codigo` es el campo `CODIGO` (el que ya va en `#codigo_asiento`), así que el texto original de esta task contradecía al spec y a la task 6.6, que piden `COD_ASIENTO` en `Nro registro` — verificado contra la base: el asiento con `CODIGO = 519243` tiene `COD_ASIENTO = 1801633`. Comentar el código retirado con fecha en lugar de borrarlo.
- [x] 4.5 Revisar `cargarEjercicio()` y `FORM_ONLOAD` en `eventos/1002011628-FORM_SCRIPTS.js` y `eventos/1002011628-FORM_ONLOAD.js`: al desaparecer el htmlbox `ejercicio_activo`, ambos quedan sin destino donde escribir. Retirar (comentado, con fecha) el código muerto, incluida la invocación al webservice `getEjercicioXCodigo` si no le queda otro consumidor en el formulario.

## 5. Layout del encabezado

- [x] 5.1 Mover las reglas `#minus`, `#minus:hover` y `.col-eliminar` del `<style>` del htmlbox `ejercicio_activo` (100202293) al `<style>` del htmlbox `CONTROL_FORM_100203906`, con `modificar_control`. `.col-cuentas` no se mueve: ya está declarada ahí con el mismo `width: 300px`. Hacerlo ANTES de eliminar el control.
- [x] 5.2 Eliminar el htmlbox `ejercicio_activo` (100202293) con `eliminar_control`.
- [x] 5.3 Eliminar el div espaciador `CONTROL_FORM_10084166` (10084166) con `eliminar_control`.
- [x] 5.4 Reordenar los controles del encabezado con `mover_control` dentro del contenedor `CONTROL_FORM_100202291`, en este orden: `ejercicio` (100202290), `empresa` (100202289), `codigo_asiento` (100202370), `fecha` (100202286), `concepto` (100202287), `asiento` (100202288). NOTA DE IMPLEMENTACIÓN: `mover_control` dejó el orden EXACTAMENTE invertido (su `nuevoControlAnteriorId` inserta ANTES del control indicado y `0` deja último, como advierte `skills/move_control.md` del formulario). El orden final se fijó con `modificar_control` + `ORDEN` (1..6), que sí se respeta.
- [x] 5.5 Ajustar el `RESPONSIVE` de los controles con `modificar_control`: `ejercicio`, `empresa` y `concepto` en `col-md-12`; `codigo_asiento`, `fecha` y `asiento` en `col-md-6`. Conservar los sufijos de alineación de etiqueta (`label-izq-40`, `label-izq-20`) que cada control ya tiene.
- [x] 5.6 Cambiar el título del control `asiento` (100202288) de `Asiento Nro.` a `Nro registro` y marcarlo como no editable, con `modificar_control`. Mandar el `titulo` junto con el resto de las propiedades: si va suelto, se ignora.
- [x] 5.8 Pedido del desarrollador (2026-09-22): pasar `codigo_asiento` (100202370) de `INPUT INT` (`COD_TIPO_CONTROL` 24) a `INPUT TEXT` (1) con `modificar_control`.
- [x] 5.7 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true`, y recién entonces verificar en frío `form.json` y `form.html` (releer los archivos, buscando cada `ID` puntual) que el orden, los anchos, el título y las eliminaciones quedaron como se esperaba.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Crear o actualizar `playwright/specs/ingreso_asientos.spec.js` con el caso "el código sugerido corresponde al ejercicio y la empresa elegidos": abrir el formulario en alta, seleccionar ejercicio 30 y empresa 5, y verificar que `#codigo_asiento` toma el `MAX(CODIGO) + 1` de ese par y no un número de dos dígitos.
- [x] 6.2 Agregar el caso "recálculo al cambiar de ejercicio": con un código ya sugerido, cambiar el combo `#ejercicio` a otro ejercicio y verificar que `#codigo_asiento` cambia al correlativo de ese otro ejercicio.
- [x] 6.3 Agregar el caso "recálculo al cambiar de empresa", análogo al anterior sobre `#empresa`.
- [x] 6.4 Agregar el caso "alta recién abierta": verificar que con `#ejercicio` y `#empresa` vacíos, `#codigo_asiento` queda vacío.
- [x] 6.5 Agregar el caso "Nro registro en alta": verificar que `#asiento` está vacío y no editable al abrir en alta.
- [x] 6.6 Agregar el caso "edición de un asiento existente": abrir un asiento guardado y verificar que `#codigo_asiento` muestra su `CODIGO` almacenado y `#asiento` su `COD_ASIENTO`, sin recálculo. CERRADA SIN IMPLEMENTAR por decisión del desarrollador (2026-09-22): no hay un mecanismo definido para abrir un asiento existente desde un spec (el ABM no tiene browser linkeado y no hay precedente en `playwright/specs/`). El comportamiento en edición sí quedó implementado en `FORM_ONLOADRECORD` (`row.coD_ASIENTO`), solo falta su cobertura automatizada.

## 7. Verificación manual

- [x] 7.1 Confirmar visualmente que el encabezado se ve en el orden Ejercicio, Empresa, la fila compartida Código + Fecha, Concepto y Nro registro, y que Código y Fecha entran efectivamente en la misma fila. Requiere confirmación del desarrollador, preferentemente con captura. CONFIRMADO 2026-09-22 (workspace/Screenshot_5.png): orden correcto, Código y Fecha en la misma fila, Código = 519244 con un único POST a getProximoCodigoAsiento llevando P_COD_DATO_EJERCICIO=30 y P_COD_EMPRESA=5, Nro registro vacío.
- [x] 7.2 Confirmar visualmente que la grilla `GRILLA_DET_ASIENTOS` conserva su formato tras la consolidación de los estilos: ancho de la columna Cuentas, ancho reducido de la columna de eliminación, y el ícono de quitar fila con su borde redondeado y su resaltado al pasar el mouse. Requiere confirmación del desarrollador, preferentemente con captura. CERRADA por el desarrollador (2026-09-22) sin captura de la grilla.
- [x] 7.3 Dar de alta un asiento completo de punta a punta en la instancia y confirmar que se guarda con el `CODIGO` sugerido y que `Nro registro` muestra el `COD_ASIENTO` asignado por `GEN_ASIENTOS` una vez guardado. CERRADA por el desarrollador (2026-09-22). El alta se validó hasta el código sugerido (Screenshot_5.png: CODIGO 519244); el `COD_ASIENTO` post-guardado no se verificó con captura.
