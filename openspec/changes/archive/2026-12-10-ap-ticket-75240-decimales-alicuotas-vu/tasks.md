# Tasks

## 1. Respaldo

- [x] 1.1 Extraer el DDL actual de `PROC_GUARDAR_SEMI_COMPPROVEEDOR` y `JKMT_TOTAL_IMPORTE_ART_PROV_NET` con `extract_ddl` (`jk3-DESARROLLO`) y guardarlos, envueltos en `SET TERM`, en `db-scripts/ordenescompra/rollback/01-PROC_GUARDAR_SEMI_COMPPROVEEDOR-rollback.sql` y `02-JKMT_TOTAL_IMPORTE_ART_PROV_NET-rollback.sql`. Verificar: cada cuerpo coincide con `RDB$PROCEDURE_SOURCE` actual y con la base de su script (`aplicados/20261104-04-...` y `aplicados/20261209-03-...`); si difiere, rehacer el script de `pendientes/` sobre la versión vigente antes de aplicar.
- [x] 1.2 Respaldo para el script 03: la versión vigente de `PROC_GUARDAR_SEMI_COMPPROVEEDOR` (la de `aplicados/20261210-01-...`) en `db-scripts/ordenescompra/rollback/03-PROC_GUARDAR_SEMI_COMPPROVEEDOR-rollback.sql`. Verificar: su cuerpo coincide con `RDB$PROCEDURE_SOURCE` actual (longitud y contenido).

## 2. Stored procedures

- [x] 2.1 Aplicar `db-scripts/ordenescompra/pendientes/01-PROC_GUARDAR_SEMI_COMPPROVEEDOR.sql` en DESARROLLO (flujo de `jkmate-apply`, con confirmación). Verificar: `RDB$PROCEDURE_SOURCE` tiene `ROUND(COALESCE(MONTO_IVA, 0), :CANT_DECIMALES)` y el literal `'Nota de crédito'` igual al del rollback; misma firma (`PCOD_COMPROBANTE_PROV` → `RESULTADO`, `MENSAJE_ERROR`, `CODIGO_COMP`, `CODIGO_HONORARIOS`, `COD_TALONARIO_RETENCION`, `NRO_COMPROBANTE_RETENCION`).
- [x] 2.2 Aplicar `db-scripts/ordenescompra/pendientes/02-JKMT_TOTAL_IMPORTE_ART_PROV_NET.sql` en DESARROLLO (mismo grupo de confirmación). Verificar con `execute-query`: `LEFBOV1.4`, neto 1.000.000, proveedor 1073741831 → `NETO_TOTAL` 1.000.000, `IVA` 100.000, `IMPUESTO` 20.000 (igual que antes); `LEFBOV1.5` sin cambios respecto de una foto tomada antes de aplicar.
- [x] 2.3 Aplicar `db-scripts/ordenescompra/pendientes/03-PROC_GUARDAR_SEMI_COMPPROVEEDOR.sql` en DESARROLLO (nuevo grupo de confirmación). Verificar: `RDB$PROCEDURE_SOURCE` tiene el `UPDATE SEMI_DET_COMP_PROV_ALICUOTAS ... ROUND(MONTO_IVA, :CANT_DECIMALES)`, la llamada a `PROC_SET_SEMI_PROV_ACT_TOTALES` y el ajuste de crédito/cuota 1; misma firma; SP válido.

## 3. Verificación sin decimales

> Para simular VU en DESARROLLO se cambia temporalmente `CONFIGURACION_GENERAL` (`DECIM_COMP` y `DECIM_CONT` a 0) con ok del desarrollador, anotando aquí los valores previos (hoy 2 y 4) y restaurándolos al terminar.
> Valores previos (2026-12-10): `DECIM_COMP` no existía (default 2); `DECIM_CONT` = 4 (`COD_CONFIGURACION` 83). Prueba: INSERT `DECIM_COMP` = 0 (`MOD_COMPRA`) y `DECIM_CONT` → 0. Restaurar: borrar la fila `DECIM_COMP` y `DECIM_CONT` → 4.

- [x] 3.1 Con `DECIM_COMP` = 0: `JKMT_TOTAL_IMPORTE_ART_PROV_NET('LEFBOV1.5', 1234, 1073741831, <fecha>)` (solo IVA) devuelve importes enteros y `NETO_TOTAL + IVA` = total esperado sin centavos.
- [x] 3.2 Con `DECIM_CONT` = 0 (después de 2.3): en `abm/facturaproveedor` (FAC COMPRAS SERVICIOS, crédito) cargar una línea, cerrar, en `btnEditarAlicuotas` dejar una base que dé `MONTO_IVA` con decimales (p. ej. base 1.410.005 al 10%), grabar y verificar: `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE` = `COMPROBANTES_PROVEEDORES.IVA`, enteros; `TOTAL` entero; `CREDITOS_PROVEEDORES.MONTO` y la suma de `CUOTAS_PROVEEDORES.MONTO_CUOTA` = `TOTAL`; asiento con diferencia 0. Restaurar la configuración.
  - Primera prueba (antes de 2.3, comprobante 129275 `0-0001-75240003`): `IMPORTE` 141.001 entero, pero cabecera 141.000,5 / total 1.551.000,5 y asiento 1332099 desbalanceado en 0,50 → se amplió el alcance.
  - Re-prueba (después de 2.3, 2026-12-10, comprobante 129276 `0-0001-75240004`, base 1.410.005): `IMPORTE` = cabecera IVA = detalle IVA = 141.001; `TOTAL` 1.551.001; crédito 1.551.001; cuotas 775.500,75 + 775.500,25 = 1.551.001; asiento 1332100 debe 141.001 + 1.410.000 = haber 1.551.001 (diferencia 0). Configuración restaurada (`DECIM_CONT` 4, sin fila `DECIM_COMP`).

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): `ordenescompra`, `generar_orden_compra` y `recepcion_mercaderia` ya están en `playwright/formularios.json`; el smoke genérico los cubre (`npm test -- -g "ordenescompra|generar_orden_compra|recepcion_mercaderia"`). Sin spec nuevo (solo SPs). `generar_orden_compra` solo abre desde `circuitos_posibles`: su falla suelta es ajena al change.
  - 2026-12-10, `--project=DESARROLLO`: 3 pasados, 1 falla (`generar_orden_compra`: el modal `bsmsg-alert` intercepta el click en `ejercitarCombos`), la ya prevista y ajena al change.
- [x] 4.2 Testing con Claude in Chrome: reproducir 3.2 (versión nueva) en la instancia web de DESARROLLO y dejar captura de la alícuota editada y del asiento balanceado.
  - 2026-12-10, comprobante 129277 `0-0001-75240005` (base 1.410.005, `DECIM_CONT`/`DECIM_COMP` = 0): alícuota editada con `MONTO_IVA` 141.000,5; grabado IVA 141.001, total y crédito 1.551.001; asiento 1332101 total debe = total haber = 1.551.001, diferencia 0. Configuración restaurada.

## Workflow follow-up

- Al archivar, subir esta migración y avisar que debe llegar a VU junto con la `codScript` 99.
