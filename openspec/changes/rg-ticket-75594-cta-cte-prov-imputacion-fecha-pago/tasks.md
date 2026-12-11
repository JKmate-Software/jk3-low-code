Scripts: `db-scripts/listado_compras_cta_cte_proveedores_imputacion/` (`pendientes/` para DESARROLLO,
con ok en `jkmate-apply`; `otras-bases/` para Flores, los corre el desarrollador a mano).

## 1. Respaldo en DESARROLLO

- [ ] 1.1 Extraer con `extract_ddl` (o `SELECT` de `RDB$PROCEDURE_SOURCE` por `firebird-desarrollo`) el
  DDL actual de `CTA_CTE_PROVEEDOR_IMPUTACION`, `PROC_CTACTEPROVEEDOR_IMPUTACION` y
  `PROC_GET_CTA_CTE_PROV_IMPU_FMT` a `rollback/cta-cte-proveedor-imputacion-rollback.sql`,
  `rollback/proc-ctacteproveedor-imputacion-rollback.sql` y
  `rollback/proc-get-cta-cte-prov-impu-fmt-rollback.sql`, con `SET TERM`. Verificar que cada archivo
  tenga la firma completa y termine en `END^`.

## 2. Base de datos en DESARROLLO

- [ ] 2.1 Aplicar `pendientes/01-cta-cte-proveedor-imputacion.sql` (retención de pagos). Verificar con
  `RDB$PROCEDURE_SOURCE CONTAINING 'ticket 75594'` y que la firma (`RDB$PROCEDURE_PARAMETERS`) no
  cambió.
- [ ] 2.2 Aplicar `pendientes/02-proc-ctacteproveedor-imputacion.sql` (borrado de
  `SEMI_CTA_CTE_PROVEEDOR`). Verificar igual que 2.1.
- [ ] 2.3 Aplicar `pendientes/03-proc-get-cta-cte-prov-impu-fmt.sql` (versión del VCS). Verificar que
  `HASH(RDB$PROCEDURE_SOURCE)` de `PROC_GET_CTA_CTE_PROV_IMPU_FMT` sea el de Plenitud
  (7812002639226957000) o, si difiere solo por fin de línea, que el cuerpo asigne `INTO :RETENCIONES`.

## 3. Reporte en DESARROLLO

- [ ] 3.1 Con `obtener_json_reporte` (11112141) y `modificar_json_reporte`: `Text23` →
  `{PROC_GET_CTA_CTE_PROV_IMPU_FMT.FECHA_COMP_IMPUTADO}` y `Text31` →
  `{PROC_GET_CTA_CTE_PROV_IMPU_FMT.RETENCIONES}`, sin tocar otros componentes. Verificar releyendo el
  JSON que ya no queden `_FMT.FECHA}` ni `_FMT.RETENCION}`.
- [ ] 3.2 Verificar con datos reales de DESARROLLO: emitir el reporte desde
  `abm/listado_compras_cta_cte_proveedores_imputacion` para GOROSTIAGA AUTOMOVILES S.A del 01/01/2021 al
  30/11/2026 (`capturar_vista_previa_reporte` o Claude in Chrome). La OP P-0011-00000638 debe mostrar
  11/11/2026 y las facturas 001-001-0004774 / 0004871 sus fechas de 2021; Sub-Totales y Total Saldo
  según `TOTAL_*`.
- [ ] 3.3 Verificar la limpieza: después de 3.2, `SELECT COUNT(*) FROM SEMI_CTA_CTE_PROVEEDOR WHERE
  COD_FILTRO = GEN_ID(GEN_SEMI_CTA_CTE_PROV, 0)` da 0.

## 4. Pase a flores-test (a mano, desarrollador)

- [ ] 4.1 Extraer de flores-test (y antes de producción, de Flores producción) el DDL actual de
  `DET_CTA_CTE_PROV_IMPUTACION`, `CTA_CTE_PROVEEDOR_IMPUTACION` y `PROC_CTACTEPROVEEDOR_IMPUTACION` a
  `otras-bases/rollback/flores-<objeto>-rollback.sql` (firma + cuerpo, con `SET TERM`), y anotar el
  hash de `SALDO_INICIAL_PROVEEDOR`. Guardar también el JSON actual del reporte 11112141 de Flores.
- [ ] 4.2 Correr `otras-bases/flores-01-semi-cta-cte-proveedor.sql`. Verificar que existan la tabla y
  `GEN_SEMI_CTA_CTE_PROV`.
- [ ] 4.3 Correr `otras-bases/flores-02-proc-get-retenciones-movi.sql`. Verificar con
  `SELECT * FROM PROC_GET_RETENCIONES_MOVI(<COD_MOVIMIENTO_FONDO de la OP P-0001-00002550>)` que dé
  8.440,99 en total.
- [ ] 4.4 Correr `otras-bases/flores-03-stubs.sql` (desde acá hasta 4.7 el listado sale vacío: seguir
  sin pausas).
- [ ] 4.5 Correr `otras-bases/flores-04-det-cta-cte-prov-imputacion.sql`. Verificar la salida
  `COD_MOVIMIENTO_FONDO_CUOTA` en `RDB$PROCEDURE_PARAMETERS`.
- [ ] 4.6 Correr `otras-bases/flores-05-cta-cte-proveedor-imputacion.sql`.
- [ ] 4.7 Correr `otras-bases/flores-06-proc-ctacteproveedor-imputacion.sql`.
- [ ] 4.8 Correr `otras-bases/flores-07-proc-get-cta-cte-prov-impu-fmt.sql`. Verificar con
  `HASH(RDB$PROCEDURE_SOURCE)` que `CTA_CTE_PROVEEDOR_IMPUTACION`, `PROC_CTACTEPROVEEDOR_IMPUTACION` y
  `PROC_GET_CTA_CTE_PROV_IMPU_FMT` coinciden con DESARROLLO y que `SALDO_INICIAL_PROVEEDOR` conserva el
  hash de 4.1.
- [ ] 4.9 Publicar en flores-test: alta del webservice `PROC_GET_CTA_CTE_PROV_IMPU_FMT` (mismo SSQL que
  DESARROLLO), link al reporte 11112141 y publicación del reporte corregido. Antes, comparar en el
  diseñador el reporte actual de Flores (guardado en 4.1) contra el de DESARROLLO y anotar si tenía algo
  propio. Confirmación del desarrollador.
- [ ] 4.10 Validar en flores-test con el caso del ticket: SUC. DE DOMINGO WEHBE, 01/11/2026 a
  30/11/2026. OP P-0001-00002484 con 18/11/2026 debajo de la FAC A-0003-00002915 (12/11/2026), OP
  00002485 con 18/11/2026 debajo de la FAC 00002909 (06/11/2026), Total Saldo 0,00. Y PERALTA S.R.L.
  noviembre 2026: la OP P-0001-00002550 muestra retención 8.440,99. Captura para el desarrollador.

## 5. Flores producción (a mano, desarrollador, con ok del cliente sobre flores-test)

- [ ] 5.1 Repetir 4.1 a 4.9 en Flores producción, fuera de horario, y verificar los hashes como en 4.8.
  Confirmación del desarrollador.

## 6. Testing

- [ ] 6.1 Testing automatizado (Playwright): el formulario `listado_compras_cta_cte_proveedores_imputacion`
  ya está en `playwright/formularios.json`; correr `npm test -- -g "listado_compras_cta_cte_proveedores_imputacion"`
  y verificar que el smoke pasa (abre el formulario; el contenido del reporte no lo cubre).
- [ ] 6.2 Testing con Claude in Chrome: emitir el reporte en DESARROLLO con el caso de 3.2 y revisar
  Fecha, Retención y totales en la vista previa Stimulsoft.
- [ ] 6.3 Verificación manual (visual del PDF en Flores): la confirma el desarrollador con la captura de
  4.10.
