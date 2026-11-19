## 1. Base de datos: columna MOSTRAR en PROC_GET_FORMATO_COMPROBANTE

- [ ] 1.1 Revalidar el respaldo: comparar `extract_ddl` (jk3-DESARROLLO) de `PROC_GET_FORMATO_COMPROBANTE` contra `db-scripts/comprobantes/rollback/proc-get-formato-comprobante-mostrar-rollback.sql`; si cambió, actualizar respaldo y pendiente antes de seguir. Verificación: cuerpos idénticos (salvo espacios).
- [ ] 1.2 Aplicar `db-scripts/comprobantes/pendientes/proc-get-formato-comprobante-mostrar.sql` en DESARROLLO (lo hace `jkmate-apply` con confirmación explícita). Verificación: `RDB$PROCEDURE_PARAMETERS` muestra la salida `MOSTRAR` y las 10 entradas sin cambios.
- [ ] 1.3 Probar el SP con datos reales de DESARROLLO: un comprobante de talonario `Pantalla` (`MOSTRAR = 1`), uno `Impresora` o `Archivo` (`MOSTRAR = 1`, mismo `JSON_PARAMETROS` que antes), uno de talonario con destino NULL (`MOSTRAR = 1`, `DESTINO_IMPRESION = 'Pantalla'`) y un `COD_MOVIMIENTO_FONDO` de cobro. Si no hay talonario fiscal en DESARROLLO, dejarlo anotado para la verificación manual (4.3). Verificación: resultados anotados en la task.
- [ ] 1.4 Confirmar que el webservice `PROC_GET_FORMATO_COMPROBANTE` devuelve la columna nueva (`consultar_webservice_por_nombre`: SQL `SELECT *`, sin columnas de salida fijas). Verificación: la respuesta de la llamada desde V2 trae `MOSTRAR`.

## 2. Emisión de Comprobante V2: factura y Recibo de Caja según destino

Archivo: `JK3-ADA/Forms/1126613961-emisioncomprobantev2/eventos/1126613961-FORM_SCRIPTS.js` (evento existente, edición directa del `.js` escribiendo el código completo y releyéndolo en frío).

- [ ] 2.1 Antes de editar, confirmar que la última versión del evento en `PROCESOS_SISTEMAS_EVENTOS` (hoy `COD_PROCESO_SISTEMA_EVENTO` 172579) coincide con el `.js` montado. Verificación: mismo contenido.
- [ ] 2.2 Agregar `imprimirReporteServidor(parametros)`: genera el PDF con `WebapiJKMT.llamada` (`stimulsoft/getreportpdf`) y lo imprime desde un iframe oculto, como `ImprimirReporte` de Ver Comprobantes (`1002011702`), con `BSAlert` ante error. Verificación: lectura en frío del `.js`.
- [ ] 2.3 Agregar `entregarComprobanteSegunDestino(fila, mensajes)`: `MOSTRAR == 0` → no hace nada (`undefined` cuenta como 1); `RESULTADO == 0` → agrega `MENSAJE_ERROR` a `mensajes`; si no, según `DESTINO_IMPRESION`: `Impresora` → `imprimirReporteServidor`, `Archivo` → `MostrarReporte(REPORTE_JK3, params)` existente, otro → `ReporteJKMT.stimulsoft(REPORTE_JK3, params, '', false)`. Verificación: lectura en frío.
- [ ] 2.4 Reescribir `mostrarReporteComprobante(codTalonarionew, nroComprobantenew, codMovimientoFondo)`: pedir el formato de la factura (`COD_TALONARIO`, `NRO_COMPROBANTE`) y, si viene `codMovimientoFondo`, el del recibo (`COD_MOVIMIENTO_FONDO`); entregar factura y luego recibo con `entregarComprobanteSegunDestino`; recién después `mostrarMensajeExitoConfirma(mensaje, () => finalizarPantallaComprobante())`. Mantener el bloque comentado de la v21. Verificación: lectura en frío contra el original (no se pierde ninguna otra función) y `grep` de `mostrarReporteComprobante`, `finalizarPantallaComprobante`, `MostrarReporte`.
- [ ] 2.5 `compilar_y_previsualizar` (formId 1126613961) y, con `exitoso: true`, verificar en frío en `form.html` que el script contiene `entregarComprobanteSegunDestino` e `imprimirReporteServidor`.

## 3. Pruebas funcionales en DESARROLLO (Claude in Chrome)

- [ ] 3.1 Factura de contado con talonarios de factura y de recibo en `Pantalla`: se abren la factura y el Recibo de Caja (dos pestañas) y luego "El proceso fue realizado con éxito"; al cerrar, recarga. Si el navegador bloquea la segunda pestaña, aplicar la mitigación de design.md (abrir el recibo al cerrar el mensaje) y repetir.
- [ ] 3.2 Factura en cuenta corriente: solo la factura, como antes.
- [ ] 3.3 Talonario de factura con destino `Archivo` (o `Impresora`, si hay uno usable en DESARROLLO): se genera el PDF y se abre en ventana (o el diálogo de impresión), sin abrir el visor en pantalla.
- [ ] 3.4 Reimpresión desde Ver Comprobantes y Ver Movimientos de Fondos del mismo comprobante: se comportan igual que antes del cambio.

## 4. Testing y verificación

- [ ] 4.1 Testing automatizado (Playwright): `emisioncomprobantev2` ya está en `playwright/formularios.json`; correr el smoke genérico con `npm test -- -g "emisioncomprobantev2"` (no hay spec que escribir: el smoke solo confirma que el formulario abre, no ejercita la emisión). Verificación: verde.
- [ ] 4.2 Testing con Claude in Chrome: registrar en esta task qué se ejercitó en el grupo 3 (comprobantes usados, talonarios, resultado).
- [ ] 4.3 Verificación manual (desarrollador, con captura o descripción): talonario de impresora fiscal → la factura no se abre ni avisa (si no hay talonario fiscal en DESARROLLO, probarlo en una base de testing con uno). 
- [ ] 4.4 Verificación manual (desarrollador): en la base de Campos de Paz, que `FORM_SCRIPTS` de `1126613961` y `PROC_GET_FORMATO_COMPROBANTE` coinciden con DESARROLLO antes de publicar, y que el talonario del Recibo de Caja tiene destino `Pantalla`/`Impresora`/`Archivo` o vacío (si es fiscal, el recibo no saldrá).
