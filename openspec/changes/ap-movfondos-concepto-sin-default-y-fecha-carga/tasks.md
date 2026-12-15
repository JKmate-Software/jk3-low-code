## 1. Quitar el autocompletado del concepto

- [x] 1.1 En `JK3-ADA/Forms/1002011621-movimientosfondos/eventos/1002011621-FORM_SCRIPTS.js`, línea 167 (dentro de `despuesDeSeleccionarTipoDeComprobante`), comentar -- no borrar -- la línea `$("#CONCEPTO").val($("#DDListTiposComprobantes option:selected").text());`, dejando el comentario con la fecha `2026-09-22` y la referencia al change `ap-movfondos-concepto-sin-default-y-fecha-carga`. Sin firmas personales.
- [x] 1.2 En `JK3-ADA/Forms/1002011621-movimientosfondos/eventos/1002011621-100202245-COD_TALONARIO_ONSELECTITEM.js`, comentar -- no borrar -- el bloque `if (talonario == null) $("#CONCEPTO").val(tipoComprobante.DESCRIPCION); else $("#CONCEPTO").val(text);` (líneas 25 y 27), con el mismo formato de comentario que 1.1. Verificar que la llamada a `generarNumeroFondo(talonario)` que la precede queda intacta.
- [x] 1.3 Confirmar que en ese mismo archivo la línea 33 (`$("#CONCEPTO").val("")` de la rama `else`, cuando se deselecciona el talonario) queda SIN modificar: limpiar el concepto al deseleccionar sigue siendo el comportamiento esperado.
- [x] 1.4 Confirmar que en `1002011621-FORM_SCRIPTS.js` las líneas 258-259 (`if (movFondo.Concepto) $("#CONCEPTO").val(movFondo.Concepto);`) quedan SIN modificar: es un concepto enviado explícitamente por el formulario llamador, no un valor por defecto redundante.
- [x] 1.5 Confirmar que el armado de leyendas de `DET_MOVIMIENTOS_FONDOS` en `1002011621-FORM_SCRIPTS.js` (líneas 837-862 y 4583-4599) queda SIN modificar: el fallback existente a `cuenta.DESCRIPCION` pasa a usarse cuando el concepto queda vacío, y ese es el comportamiento buscado.

## 2. Corregir la fecha y hora de carga

- [x] 2.1 En `JK3-ADA/Forms/1002011621-movimientosfondos/eventos/1002011621-FORM_SCRIPTS.js`, línea 2978 (dentro de `RegistrarEncabezadoMovimientoDeFondos`), cambiar `moment().format('YYYY-MM-DD HH:MM')` por `moment().format('YYYY-MM-DD HH:mm')` en la asignación de `parametros.FECHA_HORA_CARGA_E`.
- [x] 2.2 Verificar con una búsqueda en `JK3-ADA/Forms/1002011621-movimientosfondos/eventos/` que no quedó ningún otro uso de `HH:MM` en el formulario.

## 3. Compilación y verificación en frío

- [x] 3.1 Llamar la tool MCP `compilar_y_previsualizar` sobre el formulario `1002011621` y esperar su respuesta con `exitoso: true`. No continuar si devuelve error.
- [x] 3.2 Releer en frío (no reutilizar el estado previo) los archivos `eventos/1002011621-FORM_SCRIPTS.js` y `eventos/1002011621-100202245-COD_TALONARIO_ONSELECTITEM.js` y confirmar que los tres cambios quedaron persistidos tal como se esperaba. No se modificaron controles ni columnas de grilla, así que `form.json` y `form.html` no deberían registrar diferencias estructurales.

## 3b. Concepto por defecto desde imputyfacturacion

- [x] 3b.1 En `JK3-ADA/Forms/1002011621-movimientosfondos/eventos/1002011621-FORM_SCRIPTS.js`, condicionar la precarga de `movFondo.Concepto` (dentro de `despuesDeSeleccionarTipoDeComprobante`) a que el control `CONCEPTO` esté vacío: `if (movFondo.Concepto && !$("#CONCEPTO").val())`. Sin este guard, la precarga reintroduce el mismo defecto de timing del ticket, porque corre en la cadena asíncrona de `Talonario_SinJS.CargaDeDatosGenerales()`.
- [x] 3b.2 En `JK3-ADA/Forms/1111111704-imputyfacturacion/eventos/1111111704-FORM_SCRIPTS.js`, agregar la función `conceptoPorDefectoMovimientoFondo()`, que arma el concepto con la cuota (`Cuota <nro> - <cliente>`) o el rango de cuotas seleccionadas en `GRILLACUOTAS` (`Cuotas <mín> a <máx> - <cliente>`), con fallback a solo el nombre del cliente si ninguna fila tiene número de cuota, y recorte a 50 caracteres (largo de `MOVIMIENTOS_FONDOS.CONCEPTO`). El nombre del cliente sale de `$("#ClienteCargado").val()` con fallback a `DTS_CLIENTE.CLIENTE`.
- [x] 3b.3 En `continuaGrabacionDespuesDeValidacionDescuentos()` del mismo archivo, asignar `movFondo.Concepto = conceptoPorDefectoMovimientoFondo();` junto al resto del armado de `movFondo`, antes de guardarlo en la sesión `MOVIMIENTO_FONDO`.
- [x] 3b.4 Compilar ambos formularios (`compilar_y_previsualizar` sobre `1002011621` y sobre `1111111704`), esperar `exitoso: true` en las dos llamadas, y releer en frío los dos `FORM_SCRIPTS.js` para confirmar que los cambios quedaron persistidos.
- [ ] 3b.5 Verificar contra la base, después de un cobro de prueba desde `imputyfacturacion`, que `MOVIMIENTOS_FONDOS.CONCEPTO` quedó con el texto esperado y sin truncamiento inesperado. Requiere instancia real — pendiente por el entorno.

## 4. Testing automatizado (Playwright)

- [ ] 4.1 Crear `playwright/specs/movimientosfondos.spec.js` (formulario `1002011621-movimientosfondos`), cubriendo: al seleccionar o cambiar el tipo de comprobante en `DDListTiposComprobantes`, el control `CONCEPTO` no se autocompleta con la descripción del tipo de comprobante.
- [ ] 4.2 En el mismo spec, cubrir: al seleccionar un talonario en `COD_TALONARIO` con el control `CONCEPTO` ya cargado por el operador, el texto escrito se conserva.
- [ ] 4.3 En el mismo spec, cubrir: al deseleccionar el talonario en `COD_TALONARIO`, el control `CONCEPTO` se limpia (comportamiento conservado).
- [ ] 4.4 Actualizar `playwright/specs/imputyfacturacion.spec.js` para cubrir el camino modal: abrir `movimientosfondos` desde `imputyfacturacion`, escribir un concepto en el control `CONCEPTO` apenas el modal es visible (antes de que termine la carga asíncrona de tipos de comprobante y talonarios) y verificar que el texto sigue intacto una vez que el formulario terminó de inicializarse.
- [ ] 4.5 Correr la suite de Playwright afectada contra la instancia configurada y confirmar que pasa. Recordar que NO se ejecuta `npm install` dentro de `playwright/` (ver `playwright/README.md`).

## 5. Testing con Claude in Chrome

- [ ] 5.1 Ejercitar interactivamente el flujo modal contra la instancia real, que es donde se reproduce el defecto por timing: abrir `imputyfacturacion`, lanzar el modal de `movimientosfondos`, escribir el concepto lo antes posible y grabar. Verificar en `MOVIMIENTOS_FONDOS` que `CONCEPTO` guardó exactamente el texto escrito y que `FECHA_HORA_CARGA` tiene hora y minutos reales (minutos distintos del número de mes).
- [ ] 5.2 Repetir el flujo sin escribir nada en `CONCEPTO` y confirmar en `MOVIMIENTOS_FONDOS` que el concepto quedó vacío, y no con la descripción del tipo de comprobante ni la del talonario.

## 6. Verificación manual

- [ ] 6.1 Con un movimiento grabado sin concepto, revisar visualmente el comprobante impreso y la vista de Libro Banco para confirmar que las leyendas de las líneas muestran la descripción de la cuenta de fondos y que el resultado es legible para el operador. Requiere confirmación explícita del desarrollador, preferentemente con captura.
- [ ] 6.2 Abrir el modal de `movimientosfondos` desde `ordenescompra` y desde `devolucion_saldos_favor` y confirmar que ninguno de los dos flujos dependía del concepto autocompletado. Requiere confirmación explícita del desarrollador, preferentemente con captura.
