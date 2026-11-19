# Tasks

## 1. Lógica de recálculo (`FORM_SCRIPTS`)

- [x] 1.1 (2026-11-10: grabado en la BD como versión 58 de FORM_SCRIPTS; se incorporó antes el cambio de la tarea #6682 en `actualizarnrocompgrilla`, que estaba en la BD y no en disco) Agregar en `eventos/1002011643-FORM_SCRIPTS.js`, después de `calcularTotales()`, la función `recalcularLineaDesdeTotal(row)` (ver design): lee total (`.val()` de `SUBTOTAL`, sin `formatearNumero`), `CANTIDAD_A_APROBAR`, `COD_ARTICULO` y `COD_PROVEEDOR` de la fila; valida total > 0 y cantidad > 0 (si no, `BSAlert` y reasigna `FuncionesGrillas.data("ORDENES_COMPRAS").filas` sin cambios); llama a `getTotalImporteXArticulo(cod_articulo, total, codProveedor, moment().format("YYYY-MM-DD"))`; con respuesta vacía, `BSAlert` y sin cambios; si no, asigna `SUBTOTAL`, `NETO`, `IVA`, `IMPUESTO`, `PRECIO_COMPRA` = `NETO_TOTAL` / cantidad y `PRECIO_COMPRA_FINAL` = total / cantidad, reasigna `filas` y llama a `calcularTotales()`. Releer en frío el archivo completo: mismas funciones que antes (`calcularTotales`, `getTotalImporteXArticulo`, `getTotalImporteXNeto`, `volverACircuitosPosibles`, etc.) y solo la función nueva agregada

## 2. Estructura de la grilla

- [x] 2.1 `modificar_columna_grilla` sobre `CONTROL_GRID_100202446_21` (`SUBTOTAL`, grilla `ORDENES_COMPRAS`, control 100202446) con `EDITABLE` = 1, sin cambiar `CLASE` (`jk_Numero`). Ajuste pedido por el desarrollador (2026-11-11): `RESPONSIVE` = `col-md-12` y `TITULO` = "Total con IVA", porque la grilla dimensiona la columna por el largo del título y con "Total" el input no mostraba el importe completo
- [x] 2.2 Confirmar en `skills/esquema-eventos.json` que el tipo de evento 16 (blur) figura en `relaciones_controles` para `COD_TIPO_CONTROL` 1, y crear con `crear_evento_columna_grilla` el blur de esa columna con el código `recalcularLineaDesdeTotal(event.data.row);`
- [x] 2.3 `compilar_y_previsualizar` (`exitoso: true`); releer `form.json` y verificar que `CONTROL_GRID_100202446_21` tiene `"EDITABLE": 1` y el evento `CONTROL_GRID_100202446_21_BLUR` (tipo 16); verificar en `form.html` que la columna se renderiza editable (input, no `form-control-plaintext`), y que `eventos/` tiene el archivo `1002011643-100202446-21-CONTROL_GRID_100202446_21_BLUR.js` con la llamada

## 2b. Validaciones y errores al grabar (sumado 2026-11-11)

- [x] 2b.1 En `FORM_SCRIPTS`, `validarAntesGuardar`: con `PRJ_FUTURO`, recorrer las filas seleccionadas y, si falta `COD_DEPOSITO_INGRESO` o `COD_CENTRO_COSTO_DET`, `BSAlert` con la fila y el dato faltante y `return false`
- [x] 2b.2 En `FORM_SCRIPTS`, `callbackError` de `actualizarOrdenCompra` y `generarRecepcionMercaderia`: cargar el error en `resultado` en vez de `alert(error)`
- [x] 2b.3 En `BTNGENERARORDENCOMPRA_CLICK`: agregar `resultado` al `BSAlert` de cada rama de error. Releer en frío ambos archivos contra el original y verificar la versión nueva en la BD

- [x] 2b.4 (pedido del desarrollador 2026-11-11) Centro de costo con la misma opción "asignar a todas las filas" que el depósito: función `ofrecerAsignarATodasLasFilas(event, campo, descripcion)` en `FORM_SCRIPTS`, usada por el `onSelectItem` existente de depósito (reescrito) y por un `onSelectItem` nuevo en `CONTROL_GRID_100202446_27`. Tipo 24 permitido para `COD_TIPO_CONTROL` 17
- [x] 2b.5 (pedido del desarrollador 2026-11-11) Conservar el Nro Recepcion de las filas al redibujar la grilla: en `FORM_SCRIPTS`, `change` de los inputs de `CONTROL_GRID_100202446_6` guarda el valor en `RECEPCION` de la fila, y `draw.dt` llama a `actualizarInputsVisibles()`. Compilado OK; `FORM_SCRIPTS` versión 66 en la BD

- [x] 2b.6 (detectado en 3.3, 2026-11-11) `CONTROL_GRID_100202446_14_BLUR` ("Cant. recibida"): con `CANTIDAD_ANTERIOR` = 0 el total se calculaba `SUBTOTAL × cant / 0` (overflow en `JKMT_TOTAL_IMPORTE_ART_PROV`); ahora usa `PRECIO_COMPRA_FINAL × cant`, y si el webservice no devuelve datos la fila no se modifica. Guardado en la BD y compilado

- [x] 2b.7 (detectado en 3.3, 2026-11-11) `validarAntesGuardar` con `PRJ_FUTURO`: cada fila seleccionada debe tener cantidad recibida o a rechazar > 0; con cantidad recibida > 0 el total con IVA debe ser > 0; y al menos una fila seleccionada con cantidad recibida > 0 (si no, no se genera comprobante y el reporte sale vacío). `FORM_SCRIPTS` versión 68, compilado

## 3. Verificación manual (DESARROLLO, confirmada por el desarrollador)

- [x] 3.1 Cargar datos de una OC, seleccionar una fila, escribir un total nuevo y salir de la celda: "Precio C.F" = total / cantidad, "Precio Compra" = neto / cantidad y el Total de cabecera se actualiza (escenarios "Total con IVA 10 %" y "Fila seleccionada con total editado")
- [x] 3.2 (2026-11-11: confirmado por el desarrollador; con cant. recibida 5 queda Total con IVA 83.333,33 = 5 × Precio C.F 16.666,67, total de cabecera 83.333,33) Sobre esa fila, cambiar "Cant. recibida": el total escala conservando el total unitario (escenario "Cambio de cantidad después de editar el total")
- [x] 3.3 (2026-11-11: confirmado por el desarrollador: avisos de total 0 y de cantidad recibida 0 al editar el total; al grabar con cant. recibida 0 y total 0, "Debe cargar la cantidad recibida en la fila Nº 1 (artículo CATE0056)"; con cant. anterior 0 y cant. recibida 2 calcula 2 × 50.000 = 100.000 sin overflow) Escribir 0 en "Total", y editar el total de una fila con "Cant. recibida" = 0: aparece el mensaje y la fila no cambia (escenarios de "Total inválido")
- [x] 3.4 (2026-11-11: M-0001-00000518, COD 217425 en DESARROLLO: INSER59 40 u. TOTAL 700.000 (neto 636.363,64 + IVA 63.636,36), INSER60 10 u. TOTAL 1.300.000; cabecera 2.000.000 = suma de líneas; depósito 37 y centro de costo 2 en ambas) Grabar la recepción con una línea editada y verificar con un `SELECT` sobre `DET_COMPROBANTES_PROVEEDORES` del comprobante generado que `TOTAL` = total ingresado y que la cabecera suma sus líneas (escenario "Grabar una línea con total editado")

- [x] 3.5 (2026-11-11: confirmado por el desarrollador, mensajes "Debe seleccionar el depósito/centro de costo en la fila Nº 1 (artículo CATE0056)") Con `PRJ_FUTURO`, grabar con una fila seleccionada sin depósito y otra sin centro de costo: aparece el mensaje con la fila y no se graba nada (escenarios de "Depósito y centro de costo obligatorios")

- [x] 3.6 Elegir un centro de costo en una fila y aceptar la consulta: queda en todas las filas. Cargar el Nro Recepcion (cabecera + "Act. Grilla" o escrito en la fila) y después asignar depósito/centro de costo a todas o editar total/cantidad: el número se mantiene

## 4. Testing automatizado (Playwright)

- [x] 4.1 Omitida por decisión del desarrollador (2026-11-11): el smoke no corre en DESARROLLO por `google is not defined` (tarea de análisis asignada a APELAEZ); NO se ejecutó ni pasó. Verificación cubierta por las pruebas manuales 3.1-3.6. Texto original: `npm test -- -g "recepcion_mercaderia" --project=DESARROLLO` (el formulario ya está en `playwright/formularios.json`; el smoke genérico lo cubre, sin spec nuevo). Hoy falla por `google is not defined` en todo DESARROLLO (tarea de análisis asignada a APELAEZ): si sigue así, anotarlo como bloqueado por el entorno, no como pasado

## Workflow follow-up

- Pase a futuro-prod por el circuito habitual de versiones del formulario.
- Archivar con `jkmate-archive` una vez verificado.
