# Tasks

Todo se hace en plenitud-prod (`firebird-clientes`, `base: "plenitud-prod"`), por la excepción vigente hasta el 31/12/2026.
Scripts en `db-scripts/PLENITUD_SALDO_OFRENDA_T74070/otras-bases/`. El que escribe se muestra completo y requiere el ok del
desarrollador.

## 1. Preparación

- [x] 1.1 Confirmar con el desarrollador que Plenitud acepta que el saldo siga en la cuenta corriente y en la cuenta 22050101.
  Verificación: confirmación explícita.
- [x] 1.2 Correr `plenitud-prod-01-controles.sql` y guardar el resultado en el scratchpad. Es el estado previo. Verificación: C1
  muestra el registro 5473 con `SALDO` 1436878, y C4, 0 cuotas.

## 2. Corrección

- [x] 2.1 Con el ok del desarrollador, aplicar `plenitud-prod-02-bajar-saldo.sql`. Rollback: `plenitud-prod-03-rollback-saldo.sql`.
  Verificación: C1 del script 01 muestra `SALDO` 0 en el registro 5473.

## 3. Verificación

- [x] 3.1 Repetir el script 01. Verificación: en C1 solo cambió `SALDO` del registro 5473; C2 y C3 dan lo mismo que en 1.2.
- [x] 3.2 Verificación manual: el desarrollador confirma en JK3 que P-0101-00003893 no aparece para imputar y que el documento se
  sigue viendo en Ver Movimientos de Fondos. (Testing automatizado con Playwright no aplica: no se toca ningún formulario.)
