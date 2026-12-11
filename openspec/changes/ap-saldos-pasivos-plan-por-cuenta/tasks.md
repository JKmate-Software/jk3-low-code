## 1. Base de datos (`db-scripts/consulta_saldos_pasivos/`)

- [ ] 1.1 Respaldar `PRV_GET_SALDOS_PASIVOS_CORTE` tal como está en DESARROLLO con `extract_ddl` (envuelto en
  `SET TERM`) en `rollback/PRV_GET_SALDOS_PASIVOS_CORTE-rollback.sql`, antes de aplicar 1.3. Verificar que el
  archivo contiene `P_INCLUIR_CANCELADOS` y el `FROM MOVIMIENTOS_FONDOS M` actual.
- [ ] 1.2 Línea de base en DESARROLLO por `firebird-desarrollo`, antes de aplicar 1.3: para cada caso (sin cuenta
  con `P_FECHA_DESDE` amplio; un `P_COD_CUENTA` con pasivos; un `P_NRO_DOCUMENTO` con pasivos; el primero con
  `P_INCLUIR_CANCELADOS` 1) guardar `COUNT(*)`, `SUM(MONTO_ORIGINAL)`, `SUM(PAGADO_CORTE)`, `SUM(SALDO_CORTE)` de
  `PROC_LIST_SALDOS_PASIVOS_CORTE` y la lista ordenada de `COD_MOVIMIENTO_FONDO`/`COD_CUENTA`/`ITEM`; y
  `COUNT(*)`, `SUM(DEBE)`, `SUM(HABER)` de `PROC_LIST_MAYOR_PASIVOS_CORTE` del primer caso. Resultado en el
  scratchpad, citado al cerrar la task.
- [ ] 1.3 `pendientes/01-prv-get-saldos-pasivos-corte-plan.sql`: `CREATE OR ALTER` de
  `PRV_GET_SALDOS_PASIVOS_CORTE` con el `FROM` arrancando por `CUENTAS_FONDOS` y el `PLAN` explícito de design.md
  (D1). Se aplica con `jkmate-apply`; verificar que compila sin error.
- [ ] 1.4 Repetir en DESARROLLO los casos de 1.2 con el SP nuevo: conteos, sumas y orden de claves idénticos a la
  línea de base (escenarios "Mismos resultados con filtros" y "Excel detallado con el mismo contenido").

## 2. Verificación

- [ ] 2.1 Testing automatizado (Playwright): `consulta_saldos_pasivos` (111741710) ya está en
  `playwright/formularios.json`; el ritual smoke genérico lo cubre, sin spec puntual. Correr
  `npm test -- -g "consulta_saldos_pasivos"` y confirmar que pasa.
- [ ] 2.2 Testing con Claude in Chrome (vista previa del formulario en DESARROLLO): buscar con el período amplio de
  1.2, comprobar que la grilla y los totales coinciden con la línea de base y que el Excel detallado se descarga.

## Workflow follow-up

- Al archivar: migrar `PRV_GET_SALDOS_PASIVOS_CORTE` a Plenitud por ClienteFlutterMigraciones.
- Después de la migración, verificación manual en plenitud-prod (solo lectura, con confirmación del
  desarrollador): `PROC_LIST_SALDOS_PASIVOS_CORTE('01/01/2026', '10/31/2026', '10/31/2026', null, null, 0)` en
  menos de 15 s (antes 24,4 s) con el mismo conteo y totales que antes (escenario "Período amplio en Plenitud").
