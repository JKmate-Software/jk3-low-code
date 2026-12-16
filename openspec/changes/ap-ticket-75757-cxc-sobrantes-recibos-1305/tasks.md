# Tasks

Todo se hace en plenitud-prod (`firebird-clientes`, `base: "plenitud-prod"`), por la excepción vigente hasta el
31/12/2026. Las comparaciones usan como corte la fecha del día.

## 1. Estado previo

- [ ] 1.1 Confirmar que la fuente de `PROC_CUENTAS_X_COBRAR_PLENITUD` sigue igual a
  `db-scripts/cuentas_por_cobrar_plenitud/rollback/proc_cuentas_x_cobrar_plenitud_sobrantes_recibos-rollback.sql`
  (leída el 16/12/2026, 11.270 caracteres). Verificar que el texto sea idéntico; si cambió, rehacer el rollback y el
  script desde la versión vigente.
- [ ] 1.2 Guardar en el scratchpad el resultado previo del SP: filas, suma de `SALDO` por `TIPO_COMPROBANTE` y duración.
  Verificar que no haya filas de recibos.
- [ ] 1.3 Correr `PROC_GEN_CONTROL_INFORMES` para la cuenta 13050501 (ejercicio 20, desde el 01/01/2026, `P_ES_CLIENTE` 1)
  y anotar su `TRANSACCION`. Verificar que `SEMI_CONTROL_INFORMES` tenga filas para esa transacción.

## 2. Corrección del SP

- [ ] 2.1 Modificar `PROC_CUENTAS_X_COBRAR_PLENITUD`:
  `db-scripts/cuentas_por_cobrar_plenitud/pendientes/proc_cuentas_x_cobrar_plenitud_sobrantes_recibos.sql`. Verificar que el
  diff contra el rollback tenga solo el bloque de movimientos de fondos y los encabezados, y que la fuente en la base
  quede igual al script.
- [ ] 2.2 Comparar contra 1.2. Verificar que las filas previas no cambien, que las nuevas sean los recibos del filtro
  (1.182 por -39.304.131,71 al 16/12/2026) y que la duración siga siendo aceptable.
- [ ] 2.3 Revisar casos puntuales. Verificar que 66737054 traiga X-0010-00301895 en -520.600 y que 43581900 no traiga
  R-1012-00017509.

## 3. Verificación integrada

- [ ] 3.1 Repetir el control de 1.3 y comparar las dos transacciones por documento. Verificar que pasen a conciliar unos
  508 documentos y que ninguno deje de conciliar, salvo por movimientos cargados entre las dos corridas.
- [ ] 3.2 Testing automatizado (Playwright): `npm test -- specs/_smoke.spec.js -g "cuentas_por_cobrar_plenitud"`, en
  DESARROLLO. Ya está en `playwright/formularios.json`, sin spec nuevo. Verificar que pase. Solo prueba que el formulario
  abre: no cubre este cambio.
- [ ] 3.3 Verificación manual: exportar el Excel desde `btnExportar` en Plenitud para el documento 66737054. El
  desarrollador confirma que el recibo sale con saldo negativo.
- [ ] 3.4 Actualizar `docs/explorations/75757-saldos-favor-879-al-16-12.md` con el resultado real. Verificar que diga cuántos
  documentos quedan sin conciliar y por qué importe.

## Workflow follow-up

- Al terminar la conciliación: llevar el SP a DESARROLLO y subirlo por migraciones, y borrar las tablas `TMP_75757_*`
  (`docs/explorations/75757-objetos-temporales-plenitud-prod.md`).
