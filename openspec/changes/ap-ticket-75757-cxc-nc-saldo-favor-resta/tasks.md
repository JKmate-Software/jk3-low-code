# Tasks

## 1. Base del SP

- [x] 1.1 Aplicar en DESARROLLO el script de migración 107 ("Se omiten los anulados") desde la GUI de
  ClienteFlutterMigraciones. Verificar que no figure en `--pendientes` y que la fuente de
  `PROC_CUENTAS_X_COBRAR_PLENITUD` haya cambiado. Hecho el 2026-12-15: la fuente tiene `CU.ANULADO = 0`.
- [x] 1.2 Guardar el estado previo, ya con el 107, en
  `db-scripts/cuentas_por_cobrar_plenitud/rollback/proc_cuentas_x_cobrar_plenitud_nc_saldo_favor-rollback.sql`.
  Verificar que coincida con `RDB$PROCEDURE_SOURCE` y que conserve los acentos de los literales. Hecho el 2026-12-15: idéntico a la base (11.076 caracteres).
- [ ] 1.3 Guardar en el scratchpad el resultado del SP en DESARROLLO antes del cambio (filas, `SALDO` y
  `A_CUENTA` por bloque). Verificar que haya NC con saldo y con saldo 0 para comparar.

## 2. Corrección del SP

- [ ] 2.1 Modificar `PROC_CUENTAS_X_COBRAR_PLENITUD`:
  `db-scripts/cuentas_por_cobrar_plenitud/pendientes/proc_cuentas_x_cobrar_plenitud_nc_saldo_favor.sql`.
  Verificar que el diff contra el rollback tenga solo el signo, el filtro `S.SALDO <> 0`, el reinicio de
  `A_CUENTA` y el encabezado.
- [ ] 2.2 Comparar contra 1.3, mismos parámetros. Verificar que las filas con crédito no cambien, que no haya NC
  con saldo 0, que cada NC traiga `0 - SALDOS_A_FAVOR.SALDO`, que el total baje el doble del saldo a favor y que
  las cuotas periódicas traigan `A_CUENTA` 0. Al 2026-12-15: 21 NC con saldo que pasan de 7.830.550 a
  -7.830.550, 3 NC con saldo 0 que dejan de salir y 1 cuota periódica con `A_CUENTA` 5.060.000 que pasa a 0.
- [ ] 2.3 Correr el control de clientes de `PROC_GEN_CONTROL_INFORMES` (`P_ES_CLIENTE = 1`) para un tercero con NC
  pendiente. Verificar que `CUENTAS_POR_COBRAR` sea la suma de `SALDO` del SP para ese documento.

## 3. Verificación integrada

- [ ] 3.1 Testing automatizado (Playwright): `npm test -- -g "cuentas_por_cobrar_plenitud"`. Ya está en
  `playwright/formularios.json`: lo cubre el smoke genérico, sin spec nuevo. Verificar que pase.
- [ ] 3.2 Verificación manual: exportar el Excel desde `btnExportar` para un cliente con NC pendiente. El
  desarrollador confirma que la NC sale en negativo y que no hay NC con saldo 0.

## Workflow follow-up

- Antes del pase, comparar el SP de producción con el rollback de 1.2.
- Con el SP en Plenitud, al 30/09/2026 el saldo a favor debería pasar de 36.222.750 a -36.222.750 (valores de
  `plenitud-test` sin el 107).
- Retomar en otra exploración lo que proposal.md deja fuera de alcance.
