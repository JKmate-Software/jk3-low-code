# Tasks

## 1. Respaldo

- [ ] 1.1 Extraer el DDL actual de `PROC_GUARDAR_SEMI_COMPPROVEEDOR` y `JKMT_TOTAL_IMPORTE_ART_PROV_NET` con `extract_ddl` (`jk3-DESARROLLO`) y guardarlos, envueltos en `SET TERM`, en `db-scripts/ordenescompra/rollback/01-PROC_GUARDAR_SEMI_COMPPROVEEDOR-rollback.sql` y `02-JKMT_TOTAL_IMPORTE_ART_PROV_NET-rollback.sql`. Verificar: cada cuerpo coincide con `RDB$PROCEDURE_SOURCE` actual y con la base de su script (`aplicados/20261104-04-...` y `aplicados/20261209-03-...`); si difiere, rehacer el script de `pendientes/` sobre la versión vigente antes de aplicar.

## 2. Stored procedures

- [ ] 2.1 Aplicar `db-scripts/ordenescompra/pendientes/01-PROC_GUARDAR_SEMI_COMPPROVEEDOR.sql` en DESARROLLO (flujo de `jkmate-apply`, con confirmación). Verificar: `RDB$PROCEDURE_SOURCE` tiene `ROUND(COALESCE(MONTO_IVA, 0), :CANT_DECIMALES)` y el literal `'Nota de crédito'` igual al del rollback; misma firma (`PCOD_COMPROBANTE_PROV` → `RESULTADO`, `MENSAJE_ERROR`, `CODIGO_COMP`, `CODIGO_HONORARIOS`, `COD_TALONARIO_RETENCION`, `NRO_COMPROBANTE_RETENCION`).
- [ ] 2.2 Aplicar `db-scripts/ordenescompra/pendientes/02-JKMT_TOTAL_IMPORTE_ART_PROV_NET.sql` en DESARROLLO (mismo grupo de confirmación). Verificar con `execute-query`: `LEFBOV1.4`, neto 1.000.000, proveedor 1073741831 → `NETO_TOTAL` 1.000.000, `IVA` 100.000, `IMPUESTO` 20.000 (igual que antes); `LEFBOV1.5` sin cambios respecto de una foto tomada antes de aplicar.

## 3. Verificación sin decimales

> Para simular VU en DESARROLLO se cambia temporalmente `CONFIGURACION_GENERAL` (`DECIM_COMP` y `DECIM_CONT` a 0) con ok del desarrollador, anotando aquí los valores previos (hoy 2 y 4) y restaurándolos al terminar.

- [ ] 3.1 Con `DECIM_COMP` = 0: `JKMT_TOTAL_IMPORTE_ART_PROV_NET('LEFBOV1.5', 1234, 1073741831, <fecha>)` (solo IVA) devuelve importes enteros y `NETO_TOTAL + IVA` = total esperado sin centavos.
- [ ] 3.2 Con `DECIM_CONT` = 0: en `abm/ordenescompra` (`FACTURACIONPROVEEDORES`) cargar una línea, cerrar, en `btnEditarAlicuotas` dejar una base que dé `MONTO_IVA` con decimales, grabar y verificar que `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE` queda entero y `SEMI_DET_COMP_PROV_ALICUOTAS.MONTO_IVA` conserva los decimales. Restaurar la configuración.

## 4. Testing

- [ ] 4.1 Testing automatizado (Playwright): `ordenescompra`, `generar_orden_compra` y `recepcion_mercaderia` ya están en `playwright/formularios.json`; el smoke genérico los cubre (`npm test -- -g "ordenescompra|generar_orden_compra|recepcion_mercaderia"`). Sin spec nuevo (solo SPs). `generar_orden_compra` solo abre desde `circuitos_posibles`: su falla suelta es ajena al change.
- [ ] 4.2 Testing con Claude in Chrome: reproducir 3.2 en la instancia web de DESARROLLO y dejar captura de la alícuota editada y del resultado grabado.

## Workflow follow-up

- Al archivar, subir esta migración y avisar que debe llegar a VU junto con la `codScript` 99.
