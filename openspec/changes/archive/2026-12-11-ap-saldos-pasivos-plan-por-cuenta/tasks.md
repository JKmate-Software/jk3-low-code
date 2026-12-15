## 1. Base de datos (`db-scripts/consulta_saldos_pasivos/`)

- [x] 1.1 Respaldar `PRV_GET_SALDOS_PASIVOS_CORTE` tal como está en DESARROLLO con `extract_ddl` (envuelto en
  `SET TERM`) en `rollback/PRV_GET_SALDOS_PASIVOS_CORTE-rollback.sql`, antes de aplicar 1.3. Verificar que el
  archivo contiene `P_INCLUIR_CANCELADOS` y el `FROM MOVIMIENTOS_FONDOS M` actual.
- [x] 1.2 Línea de base en DESARROLLO por `firebird-desarrollo`, antes de aplicar 1.3: para cada caso (sin cuenta
  con `P_FECHA_DESDE` amplio; un `P_COD_CUENTA` con pasivos; un `P_NRO_DOCUMENTO` con pasivos; el primero con
  `P_INCLUIR_CANCELADOS` 1) guardar `COUNT(*)`, `SUM(MONTO_ORIGINAL)`, `SUM(PAGADO_CORTE)`, `SUM(SALDO_CORTE)` de
  `PROC_LIST_SALDOS_PASIVOS_CORTE` y la lista ordenada de `COD_MOVIMIENTO_FONDO`/`COD_CUENTA`/`ITEM`; y
  `COUNT(*)`, `SUM(DEBE)`, `SUM(HABER)` de `PROC_LIST_MAYOR_PASIVOS_CORTE` del primer caso. Resultado en el
  scratchpad, citado al cerrar la task.
- [x] 1.3 `pendientes/01-prv-get-saldos-pasivos-corte-plan.sql`: `CREATE OR ALTER` de
  `PRV_GET_SALDOS_PASIVOS_CORTE` con el `FROM` arrancando por `CUENTAS_FONDOS` y el `PLAN` explícito de design.md
  (D1). Se aplica con `jkmate-apply`; verificar que compila sin error.
- [x] 1.4 Repetir en DESARROLLO los casos de 1.2 con el SP nuevo: conteos, sumas y orden de claves idénticos a la
  línea de base (escenarios "Mismos resultados con filtros" y "Excel detallado con el mismo contenido").

## 2. Verificación

- [x] 2.1 Testing automatizado (Playwright): `consulta_saldos_pasivos` (111741710) ya está en
  `playwright/formularios.json`; el ritual smoke genérico lo cubre, sin spec puntual. Correr
  `npm test -- -g "consulta_saldos_pasivos"` y confirmar que pasa.
- [x] 2.2 Testing con Claude in Chrome (vista previa del formulario en DESARROLLO), después del grupo 3: buscar con
  el período amplio de 1.2, comprobar que la grilla y los totales coinciden con la línea de base y que el Excel
  detallado se descarga con las columnas Debe y Haber y sin la columna Saldo (escenario "Excel detallado sin
  saldo").
  - Resultado (2026-12-11): grilla con 126 filas y totales 5.117.323 / 0 / 5.117.323, igual a la línea de base.
    La descarga no se puede probar en DESARROLLO: la web (`telemedicina.jakemate.net:7950`) no publica
    `WebapiJKMT.exportar` ("WebapiJKMT.exportar is not a function", también afecta a `BTN_EXPORTAR`; ajeno a
    este change). La ausencia de `SALDO` se verificó sobre el SP (`RDB$PROCEDURE_PARAMETERS`, task 3.3).
    Aceptado por el desarrollador; la descarga real queda para la verificación en Plenitud post-migración.

## 3. Excel detallado sin saldo (`db-scripts/consulta_saldos_pasivos/`)

- [x] 3.1 Respaldar `PROC_LIST_MAYOR_PASIVOS_CORTE` tal como está en DESARROLLO con `extract_ddl` (envuelto en
  `SET TERM`, reponiendo el `DEFAULT 0` de `P_INCLUIR_CANCELADOS` que `extract_ddl` no devuelve) en
  `rollback/PROC_LIST_MAYOR_PASIVOS_CORTE-rollback.sql`, antes de aplicar 3.2. Verificar que contiene `SALDO`.
- [x] 3.2 `pendientes/02-proc-list-mayor-pasivos-corte-sin-saldo.sql`: `CREATE OR ALTER` de
  `PROC_LIST_MAYOR_PASIVOS_CORTE` igual al vigente sin el campo de salida `SALDO` ni su acumulado (design.md D3).
  Se aplica con `jkmate-apply`; verificar que compila sin error.
- [x] 3.3 Verificar en DESARROLLO: el caso M de la línea de base (1.2) sigue en `COUNT(*)` 126, `SUM(DEBE)` 0,
  `SUM(HABER)` 5117323, y `RDB$PROCEDURE_PARAMETERS` de `PROC_LIST_MAYOR_PASIVOS_CORTE` ya no tiene la salida
  `SALDO`.

## Workflow follow-up

- Al archivar: migrar `PRV_GET_SALDOS_PASIVOS_CORTE` y `PROC_LIST_MAYOR_PASIVOS_CORTE` a Plenitud por
  ClienteFlutterMigraciones.
- Después de la migración, verificación manual en plenitud-prod (solo lectura, con confirmación del
  desarrollador): `PROC_LIST_SALDOS_PASIVOS_CORTE('01/01/2026', '10/31/2026', '10/31/2026', null, null, 0)` en
  menos de 15 s (antes 24,4 s) con el mismo conteo y totales que antes (escenario "Período amplio en Plenitud").
