# Tasks

## 1. Base del SP

- [x] 1.1 Aplicar en DESARROLLO el script de migración 107 ("Se omiten los anulados") desde la GUI de
  ClienteFlutterMigraciones. Verificar que no figure en `--pendientes` y que la fuente de
  `PROC_CUENTAS_X_COBRAR_PLENITUD` haya cambiado. Hecho el 2026-12-15: la fuente tiene `CU.ANULADO = 0`.
- [x] 1.2 Guardar el estado previo, ya con el 107, en
  `db-scripts/cuentas_por_cobrar_plenitud/rollback/20261215-proc_cuentas_x_cobrar_plenitud_nc_saldo_favor-rollback.sql`.
  Verificar que coincida con `RDB$PROCEDURE_SOURCE` y que conserve los acentos de los literales. Hecho el 2026-12-15: idéntico a la base (11.076 caracteres).
- [x] 1.3 Guardar en el scratchpad el resultado del SP en DESARROLLO antes del cambio (filas, `SALDO` y
  `A_CUENTA` por bloque). Verificar que haya NC con saldo y con saldo 0 para comparar. Hecho el 2026-12-15 (corte
  2026-12-15): crédito 235 filas / 810.783.835; NC 24 filas / 7.830.550 (3 en 0); cuotas periódicas 1 fila / 94.000.

## 2. Corrección del SP

- [x] 2.1 Modificar `PROC_CUENTAS_X_COBRAR_PLENITUD`:
  `db-scripts/cuentas_por_cobrar_plenitud/aplicados/20261215-proc_cuentas_x_cobrar_plenitud_nc_saldo_favor.sql`.
  Verificar que el diff contra el rollback tenga solo el signo, el filtro `S.SALDO <> 0`, el reinicio de
  `A_CUENTA` y el encabezado.
- [x] 2.2 Comparar contra 1.3, mismos parámetros. Verificar que las filas con crédito no cambien, que no haya NC
  con saldo 0, que cada NC traiga `0 - SALDOS_A_FAVOR.SALDO`, que el total baje el doble del saldo a favor y que
  las cuotas periódicas traigan `A_CUENTA` 0. Al 2026-12-15: 21 NC con saldo que pasan de 7.830.550 a
  -7.830.550, 3 NC con saldo 0 que dejan de salir y 1 cuota periódica con `A_CUENTA` 5.060.000 que pasa a 0. Hecho el 2026-12-15: todo
  coincide y el bloque con crédito no cambió.
- [x] 2.3 Correr el control de clientes de `PROC_GEN_CONTROL_INFORMES` (`P_ES_CLIENTE = 1`) para un tercero con NC
  pendiente. Verificar que `CUENTAS_POR_COBRAR` sea la suma de `SALDO` del SP para ese documento.
  Hecho el 2026-12-15 (ejercicio 49, cuenta 1658, corte 2026-12-15): los 190 terceros coinciden con el SP, total
  803.047.285, y 14 quedan en negativo. La cuenta no tiene asientos en DESARROLLO: falta contrastar contra
  contabilidad en Plenitud.

## 3. Verificación integrada

- [x] 3.1 Testing automatizado (Playwright): `npm test -- -g "cuentas_por_cobrar_plenitud"`. Ya está en
  `playwright/formularios.json`: lo cubre el smoke genérico, sin spec nuevo. Verificar que pase. Hecho el 2026-12-15 con
  `npm test -- specs/_smoke.spec.js -g "cuentas_por_cobrar_plenitud"`: 1 pasó. Sin el archivo, la corrida falla por
  `loadConfig` en `crm_paso3.spec.js` y `modificarcontratos.spec.js`, ajenos a este change.
- [x] 3.2 Verificación manual en plenitud-prod (decisión del desarrollador: en DESARROLLO no es válida), con el SP ya
  pasado por el desarrollador. Antes del pase, comparar el SP de producción con el rollback de 1.2 y guardar los
  totales. Después, exportar el Excel desde `btnExportar` para un cliente con NC pendiente y correr el control de
  clientes de `abm/control_informes_contable`. El desarrollador confirma que la NC sale en negativo, que no hay NC
  con saldo 0 y que `CUENTAS_POR_COBRAR` se acerca a `SALDOS_3RO`.
  Avance: SP aplicado por el desarrollador en plenitud-prod (largo 11.270). Al 30/09/2026 quedan 5 NC con saldo, todas
  en negativo (-147.903). Facturas sin
  cambio de saldo (1.592.282.946,517) y Excel del cliente 7454916 con la NC en -65.000, confirmado por el desarrollador.
  Control de clientes (transacción 3722406): la CxC coincide con el SP (1.592.135.043,517), pero no se acerca a
  `SALDOS_3RO` (diferencia neta 277.568.246,80). Las NC no la explican: sigue en un change aparte sobre el control.

## Workflow follow-up

- En plenitud-prod, al 30/09/2026, el saldo a favor pasa de 147.903 a -147.903 (los 36.222.750 eran de `plenitud-test`,
  copia anterior). Producción ya excluía las cuotas anuladas (`CU.ANULADO <> 1`).
- El rollback de producción es la versión del backup que guarda el desarrollador, no la de `db-scripts/`.
- Retomar en otra exploración lo que proposal.md deja fuera de alcance.
