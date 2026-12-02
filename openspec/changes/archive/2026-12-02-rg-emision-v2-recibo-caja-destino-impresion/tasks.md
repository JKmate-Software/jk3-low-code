## 1. Base de datos: columna MOSTRAR en PROC_GET_FORMATO_COMPROBANTE

- [x] 1.1 Revalidar el respaldo: comparar `extract_ddl` (jk3-DESARROLLO) de `PROC_GET_FORMATO_COMPROBANTE` contra `db-scripts/comprobantes/rollback/proc-get-formato-comprobante-mostrar-rollback.sql`; si cambió, actualizar respaldo y pendiente antes de seguir. Verificación: cuerpos idénticos (salvo espacios).
- [x] 1.2 Aplicar `db-scripts/comprobantes/pendientes/proc-get-formato-comprobante-mostrar.sql` en DESARROLLO (lo hace `jkmate-apply` con confirmación explícita). Verificación: `RDB$PROCEDURE_PARAMETERS` muestra la salida `MOSTRAR` y las 10 entradas sin cambios.
- [x] 1.3 Probar el SP con datos reales de DESARROLLO: un comprobante de talonario `Pantalla` (`MOSTRAR = 1`), uno `Impresora` o `Archivo` (`MOSTRAR = 1`, mismo `JSON_PARAMETROS` que antes), uno de talonario con destino NULL (`MOSTRAR = 1`, `DESTINO_IMPRESION = 'Pantalla'`) y un `COD_MOVIMIENTO_FONDO` de cobro. Si no hay talonario fiscal en DESARROLLO, dejarlo anotado para la verificación manual (4.3). Verificación: resultados anotados en la task.
  - 2026-10-30: talonario 463 `P-0001-07926134` (Pantalla) → `MOSTRAR 1`; 1073742109 `L-0002-00029670` (Archivo, sin formato web) → `MOSTRAR 1`, `DESTINO_IMPRESION 'Pantalla'` como antes; 1073742657 `B-0114-00004704` (Impresora) → `MOSTRAR 1` con `_nombreReporte_`/`folder` en el JSON como antes; 1073741833 `L-0001-00161935` (NULL) → `MOSTRAR 1`, `'Pantalla'`; movimiento 1075051885 (cobro `R-0003-00027423`) → `reporteReciboCaja`, `MOSTRAR 1`. No hay talonarios fiscales en DESARROLLO: `MOSTRAR = 0` queda para 4.3.
- [x] 1.4 Confirmar que el webservice `PROC_GET_FORMATO_COMPROBANTE` devuelve la columna nueva (`consultar_webservice_por_nombre`: SQL `SELECT *`, sin columnas de salida fijas). Verificación: la respuesta de la llamada desde V2 trae `MOSTRAR`.
  - 2026-10-30: `COD_METODO_WEBSERVICE` 111741472, `DATASET_SQL` con `SELECT * FROM PROC_GET_FORMATO_COMPROBANTE(...)`: devuelve `MOSTRAR` sin cambios en el webservice. La llamada real desde V2 se confirma en el grupo 3.

## 2. Emisión de Comprobante V2: factura y Recibo de Caja según destino

Archivo: `JK3-ADA/Forms/1126613961-emisioncomprobantev2/eventos/1126613961-FORM_SCRIPTS.js` (evento existente, edición directa del `.js` escribiendo el código completo y releyéndolo en frío).

- [x] 2.1 Antes de editar, confirmar que la última versión del evento en `PROCESOS_SISTEMAS_EVENTOS` (hoy `COD_PROCESO_SISTEMA_EVENTO` 172579) coincide con el `.js` montado. Verificación: mismo contenido.
- [x] 2.2 Agregar `imprimirReporteServidor(parametros)`: genera el PDF con `WebapiJKMT.llamada` (`stimulsoft/getreportpdf`) y lo imprime desde un iframe oculto, como `ImprimirReporte` de Ver Comprobantes (`1002011702`), con `BSAlert` ante error. Verificación: lectura en frío del `.js`.
- [x] 2.3 Agregar `entregarComprobanteSegunDestino(fila, mensajes)`: `MOSTRAR == 0` → no hace nada (`undefined` cuenta como 1); `RESULTADO == 0` → agrega `MENSAJE_ERROR` a `mensajes`; si no, según `DESTINO_IMPRESION`: `Impresora` → `imprimirReporteServidor`, `Archivo` → `MostrarReporte(REPORTE_JK3, params)` existente, otro → `ReporteJKMT.stimulsoft(REPORTE_JK3, params, '', false)`. Verificación: lectura en frío.
- [x] 2.4 Reescribir `mostrarReporteComprobante(codTalonarionew, nroComprobantenew, codMovimientoFondo)`: pedir el formato de la factura (`COD_TALONARIO`, `NRO_COMPROBANTE`) y, si viene `codMovimientoFondo`, el del recibo (`COD_MOVIMIENTO_FONDO`); entregar factura y luego recibo con `entregarComprobanteSegunDestino`; recién después `mostrarMensajeExitoConfirma(mensaje, () => finalizarPantallaComprobante())`. Mantener el bloque comentado de la v21. Verificación: lectura en frío contra el original (no se pierde ninguna otra función) y `grep` de `mostrarReporteComprobante`, `finalizarPantallaComprobante`, `MostrarReporte`.
- [x] 2.5 `compilar_y_previsualizar` (formId 1126613961) y, con `exitoso: true`, verificar en frío en `form.html` que el script contiene `entregarComprobanteSegunDestino` e `imprimirReporteServidor`.
  - 2026-10-30: compilación `exitoso: true`. `form.html` no embebe el JS de eventos (tampoco contenía `mostrarReporteComprobante` antes): se verificó en cambio que `form.json` declara el evento 1030 `FORM_SCRIPTS` y que la versión guardada en `PROCESOS_SISTEMAS_EVENTOS` (172593, `COD_MODIFICACION` 154, 169093 caracteres) es la editada: `node --check` OK y 223 ocurrencias de `function ` = 213 originales + 2 + 8 agregadas (no se perdió código).

## 3. Pruebas funcionales en DESARROLLO (Claude in Chrome)

> 2026-12-02: el desarrollador confirmó que el ticket 75132 quedó resuelto y verificado en Testing
> y Producción (incluido el fix de 2026-11-27 para el camino con modelo de movimiento de fondos).
> 3.1–3.4 y 4.2–4.4 se marcan por esa confirmación; no se registró el detalle de cada prueba.

- [x] 3.1 Factura de contado con talonarios de factura y de recibo en `Pantalla`: se abren la factura y el Recibo de Caja (dos pestañas) y luego "El proceso fue realizado con éxito"; al cerrar, recarga. Si el navegador bloquea la segunda pestaña, aplicar la mitigación de design.md (abrir el recibo al cerrar el mensaje) y repetir.
- [x] 3.2 Factura en cuenta corriente: solo la factura, como antes.
- [x] 3.3 Talonario de factura con destino `Archivo` (o `Impresora`, si hay uno usable en DESARROLLO): se genera el PDF y se abre en ventana (o el diálogo de impresión), sin abrir el visor en pantalla.
- [x] 3.4 Reimpresión desde Ver Comprobantes y Ver Movimientos de Fondos del mismo comprobante: se comportan igual que antes del cambio.

## 4. Testing y verificación

- [x] 4.1 Testing automatizado (Playwright): `emisioncomprobantev2` ya está en `playwright/formularios.json`; correr el smoke genérico con `npm test -- -g "emisioncomprobantev2"` (no hay spec que escribir: el smoke solo confirma que el formulario abre, no ejercita la emisión). Verificación: verde.
  - 2026-10-30: `npm test -- -g "emisioncomprobantev2" --project=DESARROLLO` → 1 passed, 0 fallas reales.
- [x] 4.2 Testing con Claude in Chrome: registrar en esta task qué se ejercitó en el grupo 3 (comprobantes usados, talonarios, resultado).
  - Sin Claude in Chrome: el grupo 3 lo probó a mano el desarrollador; en testing se detectó y corrigió el caso con modelo de movimiento de fondos (talonario 1142, `E-0001-00242829`, recibo 670423). Confirmado resuelto en Testing y Producción el 2026-12-02.
- [x] 4.3 Verificación manual (desarrollador, con captura o descripción): talonario de impresora fiscal → la factura no se abre ni avisa (si no hay talonario fiscal en DESARROLLO, probarlo en una base de testing con uno). 
- [x] 4.4 Verificación manual (desarrollador): en la base de Campos de Paz, que `FORM_SCRIPTS` de `1126613961` y `PROC_GET_FORMATO_COMPROBANTE` coinciden con DESARROLLO antes de publicar, y que el talonario del Recibo de Caja tiene destino `Pantalla`/`Impresora`/`Archivo` o vacío (si es fiscal, el recibo no saldrá).

## Para retomar (pausa del 2026-10-30, seguir el lunes 2026-11-02)

**Estado:** 9/17 tasks. Hecho: grupo 1 (SP aplicado y probado en DESARROLLO), grupo 2 (JS de V2
editado y compilado) y 4.1 (smoke Playwright verde). En DESARROLLO ya corre la versión nueva: el SP
con `MOSTRAR` y `FORM_SCRIPTS` versión 172593 (`COD_MODIFICACION` 154).

**Dónde quedó:** antes del grupo 3. Las pruebas en el navegador emiten comprobantes reales en
DESARROLLO (factura de contado + Recibo de Caja, factura en cuenta corriente, emisión con talonario
`Archivo`/`Impresora`) y el desarrollador todavía no dio el ok para grabarlos.

**Al retomar:**
1. Pedir al desarrollador el ok para emitir en DESARROLLO y si quiere usar un cliente, artículo o
   talonario puntual (si no, elegir uno de prueba).
2. Antes de probar, revalidar que nadie pisó lo aplicado: `FORM_SCRIPTS` de `1126613961` sigue en
   172593 (o una versión posterior que conserve `entregarComprobanteSegunDestino`) y
   `PROC_GET_FORMATO_COMPROBANTE` sigue devolviendo `MOSTRAR`.
3. Grupo 3 con Claude in Chrome (credenciales en `playwright/local/DESARROLLO.json`) y registrar
   en 4.2 qué se usó y qué pasó.
4. Mirar en 3.1 si el navegador bloquea la segunda pestaña (el recibo se abre desde un callback);
   si la bloquea, aplicar la mitigación de design.md y repetir.
5. Pedir al desarrollador las verificaciones manuales 4.3 (talonario fiscal, no hay en DESARROLLO)
   y 4.4 (base de Campos de Paz).

**A tener en cuenta en las pruebas:**
- Si factura y recibo tienen ambos destino `Archivo`, el `MostrarReporte` existente de V2 abre los
  dos en la misma ventana con nombre fijo ("Saldos Valorizados"): el segundo reemplazaría al primero.
  Hoy no se da en DESARROLLO; si aparece, es un ajuste a proponer (nombre de ventana por comprobante).
- Talonarios usados en 1.3 (sirven de referencia): 1073742657 (`Impresora`), 1073742109 (`Archivo`,
  sin formato web → se trata como `Pantalla`), 1073742085 (cobros, `Pantalla`).

**2026-11-03:** el desarrollador dio el ok para emitir en DESARROLLO. Revalidado: `FORM_SCRIPTS`
sigue en 172593 (con `entregarComprobanteSegunDestino`) y el SP devuelve `MOSTRAR`. Claude in Chrome
no está disponible en la sesión: el desarrollador hace el grupo 3 a mano y pasa, por prueba,
comprobante, talonario y resultado (y si Chrome bloqueó la segunda pestaña en 3.1). Con eso se
completa 4.2 y se marcan 3.1–3.4.

**2026-11-27:** el desarrollador decidió pasarlo a `medellin-test`. Scripts y análisis de
dependencias en `docs/explorations/75132-pase-medellin/` (SP = versión de Medellín + `MOSTRAR`;
`FORM_SCRIPTS` = versión de Medellín + el cambio; después, compilar el formulario allá).

**2026-11-27 (tarde):** en testing (Milton) una factura de contado (talonario 1142,
`E-0001-00242829`) mostró solo la factura. El SP devolvía bien el recibo del cobro (670423:
`reporteReciboCaja_mex`, `Pantalla`, `MOSTRAR 1`). Causa: con modelo de movimiento de fondos,
`continuarMovimientoFondoInterno(codMovFondo)` pasaba `movFondo.COD_MOVIMIENTO_FONDO` (global vacía
en ese camino). Corregido en DESARROLLO (`FORM_SCRIPTS` 173143, compilado `exitoso: true`,
`node --check` OK, 223 `function `) y en el pase (`03-fix-recibo-con-modelo.sql`). Las pruebas del
grupo 3 tienen que cubrir los dos caminos de contado: con modelo y con el modal de Movimientos de Fondos.

**Después del change:** comentar el ticket 75132, publicar SP + formulario juntos en Campos de Paz,
y proponer el change aparte para que los demás formularios de emisión lean `MOSTRAR`.
