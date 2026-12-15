# Tasks

## 1. Respaldo

- [x] 1.1 Extraer el DDL actual de `PROC_DET_CBTES_PEND_PREVS_CIRC` en DESARROLLO con `extract_ddl` (`jk3-*`), envuelto en `SET TERM`, a `db-scripts/recepcion_mercaderia/rollback/PROC_DET_CBTES_PEND_PREVS_CIRC-rollback.sql`; verificar que contiene `DCP.TOTAL / DCP.CANTIDAD_PENDIENTE` y la firma de 7 parámetros de entrada y 2 de salida

## 2. Procedure

- [x] 2.1 Aplicar `db-scripts/recepcion_mercaderia/pendientes/PROC_DET_CBTES_PEND_PREVS_CIRC.sql` en DESARROLLO (flujo de `jkmate-apply`, con confirmación del programador); verificar con `SELECT RDB$PROCEDURE_SOURCE FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PROC_DET_CBTES_PEND_PREVS_CIRC'` que la fuente contiene `DCP.TOTAL / DCP.CANTIDAD` y ya no `DCP.TOTAL / DCP.CANTIDAD_PENDIENTE`, y que la firma (parámetros y columnas de salida) no cambió
- [x] 2.2 Verificar con datos de DESARROLLO una línea de OC del circuito con recepción parcial previa (`CANTIDAD_PENDIENTE < CANTIDAD`): tras ejecutar el procedure, la fila de `SEMI_DET_CIRCUITO_COMPRAS` de su `SEMI_ORDEN_COMPRA_FILTRO` tiene `PRECIO_COMPRA_FINAL` = `TOTAL / CANTIDAD` de esa línea (escenarios "Línea con recepción parcial previa" y "Línea sin recepciones previas" de la spec). Si no hay un caso así en DESARROLLO, generarlo recepcionando parcialmente una OC desde `recepcion_mercaderia`

## 3. Verificación funcional

- [x] 3.1 En `recepcion_mercaderia` (DESARROLLO), sobre la línea con recepción parcial previa: confirmar que la columna `SUBTOTAL` de `ORDENES_COMPRAS` muestra cantidad pendiente × precio unitario, grabar, y verificar en `DET_COMPROBANTES_PROVEEDORES` del comprobante generado que `TOTAL` = cantidad × `TOTAL/CANTIDAD` de la línea de OC y que `COMPROBANTES_PROVEEDORES.TOTAL` es la suma de las líneas (escenarios de "El comprobante de recepción se valoriza por la cantidad recibida")
- [x] 3.2 Repetir 3.1 cambiando `CANTIDAD_A_APROBAR` a un valor menor que el pendiente antes de grabar; verificar `TOTAL` de la línea = cantidad aprobada × precio unitario (escenario "Recepción parcial de lo pendiente")
- [x] 3.3 Facturar desde `abm/circuitosposibles` (botón *Procesar tareas pendientes*) la recepción de 3.1 y verificar en `abm/facturaproveedor` que cada línea de la prefactura tiene importe = cantidad × `TOTAL/CANTIDAD` de la línea de recepción (escenario "Factura de una recepción completa"). Si es posible, facturar primero una parte de una línea y después el saldo, verificando el escenario "Factura del saldo de una recepción parcialmente facturada"

## 4. Redirección tras el reporte (`recepcion_mercaderia`)

- [x] 4.1 Reescribir completo `eventos/1002011643-100202447-BTNGENERARORDENCOMPRA_CLICK.js` cambiando solo `ReporteJKMT.stimulsoft('ReporteNotaPedido', parametros, '', false).then(volverACircuitosPosibles, volverACircuitosPosibles);` por `new Promise(function (resolve) { resolve(ReporteJKMT.stimulsoft('ReporteNotaPedido', parametros, '', false)); }).then(volverACircuitosPosibles, volverACircuitosPosibles);` (ver design); releer en frío contra el original (`validarAntesGuardar`, `actualizarOrdenCompra`, `generarRecepcionMercaderia`, `BSAlert` y parámetros intactos)
- [x] 4.2 `compilar_y_previsualizar` (`exitoso: true`) y verificar en `form.html` que el evento de `BTNGENERARORDENCOMPRA` contiene `new Promise` y ya no `stimulsoft(...)` seguido de `.then`
- [x] 4.3 Verificación manual en DESARROLLO (confirmada por el desarrollador): grabar una recepción desde `circuitosposibles`; se abre `ReporteNotaPedido`, la consola no muestra `TypeError` y el navegador vuelve a `/abm/circuitosposibles` con `VCODPERFIL`/`VDESPERFIL`

## 4b. Total de cabecera al cambiar la cantidad recibida (`recepcion_mercaderia`)

- [x] 4b.1 Reescribir completo `eventos/1002011643-100202446-14-CONTROL_GRID_100202446_14_BLUR.js` agregando `calcularTotales();` al final, después de `FuncionesGrillas.data("ORDENES_COMPRAS").filas = filaData;`; releer en frío contra el original
- [x] 4b.2 `compilar_y_previsualizar` (`exitoso: true`) y verificar que la última versión de `CONTROL_GRID_100202446_14_BLUR` en `DET_PROC_SIS_CONTROL_EVENTOS` termina con `calcularTotales();` (el código de eventos de columna no se incrusta en `form.html`)
- [x] 4b.3 Verificación manual en DESARROLLO (confirmada por el desarrollador): seleccionar una fila, cambiar "Cant. recibida" y salir del campo; el Total de la cabecera = suma de los `SUBTOTAL` de las filas seleccionadas

## 5. Testing automatizado (Playwright)

- [x] 5.1 **Omitida por decisión del desarrollador (2026-11-05)**: el smoke no pasó por errores del entorno de DESARROLLO (`google is not defined` también en `ver_movimientos_fondos`, sin cambios); tarea de análisis asignada a APELAEZ (100936). La verificación funcional se hizo a mano (3.x, 4.3, 4b.3). Texto original: Correr el smoke genérico de los formularios consumidores de `PROC_DET_CBTES_PEND_PREVS_CIRC`: `npm test -- -g "recepcion_mercaderia"`, `npm test -- -g "generar_orden_compra"`, `npm test -- -g "pedir_cotizacion"`, `npm test -- -g "circuitosposibles"`; todos deben pasar (los que no estén en `playwright/formularios.json` se anotan como no cubiertos). No hace falta spec nuevo: no hay cambios estructurales (procedure y edición de un evento existente)

## 6. Corrección de datos en futuro-prod (la ejecuta el desarrollador a mano)

- [x] 6.1 (2026-11-10, copia de futuro-prod del 2026-11-09. Decisión del desarrollador: sin filtro de fecha, 2 decimales, excluir 246824 y 246934 por precio cargado a mano después del fix. Resultado: 148 comprobantes / 291 líneas, 4.1-4.3 sin filas, 246344 = 10.062.500, 246477 = 17.077.500, 246824 y 246934 sin cambios. Correr con SQL Player confirmando el commit y verificar desde el SQL Editor) Ensayar en una copia de futuro-prod (restore reciente) `db-scripts/recepcion_mercaderia/correccion-futuro-prod/01-respaldo-y-correccion.sql`: verificar con sus consultas que el 246344 queda en 10.062.500, que no quedan líneas con diferencia contra `TOTAL_NUEVO`, que cada cabecera es la suma de su detalle, y revisar la lista de excluidas
- [x] 6.2 (2026-11-10: rollback probado en la copia, 246344 volvió a 55.487.500 y el detalle a sus totales originales; después se volvió a correr `01`) En la misma copia, ejecutar `02-rollback.sql` y verificar que sus consultas devuelven 0 diferencias y el 246344 vuelve a 55.487.500; después volver a correr `01` para dejar la copia corregida
- [x] 6.3 (verificado en futuro-prod el 2026-11-05: la fuente tiene `IIF(DCP.CANTIDAD = 0, 0, DCP.TOTAL / DCP.CANTIDAD)`) Confirmar que `PROC_DET_CBTES_PEND_PREVS_CIRC` corregido ya está en futuro-prod (fuente con `DCP.TOTAL / DCP.CANTIDAD`); si no, no corregir todavía
- [x] 6.4 (2026-11-10, ejecutado por el desarrollador en futuro-prod y verificado en lectura por el agente: 148 comprobantes / 291 líneas, 0 diferencias en líneas y cabeceras, 246344 = 10.062.500, 246477 = 17.077.500, 246824 y 246934 sin cambios) Lo antes posible tras 6.3 (las recepciones infladas sin facturar pasan su precio a la factura), ejecutar `01-respaldo-y-correccion.sql` en futuro-prod fuera de horario, revisar la verificación y hacer `COMMIT`; verificar con `SELECT TOTAL FROM COMPROBANTES_PROVEEDORES WHERE COD_COMPROBANTE_PROVEEDOR = 246344` = 10.062.500 y que la consulta de afectados del script devuelve 0 filas
- [x] 6.5 (2026-11-17: ejecutado por el desarrollador en futuro-prod; verificado en lectura que no queda ninguna tabla BKP_RM_CIRC_* y que 246344 = 10.062.500 y 246477 = 17.077.500) Con la corrección validada por el cliente, ejecutar `03-limpieza.sql` y verificar que las tablas `BKP_RM_CIRC_*` ya no existen

## Workflow follow-up

- Pase del procedure a las bases de clientes por el circuito habitual de versiones.
- Archivar el change con `jkmate-archive` una vez verificado.
