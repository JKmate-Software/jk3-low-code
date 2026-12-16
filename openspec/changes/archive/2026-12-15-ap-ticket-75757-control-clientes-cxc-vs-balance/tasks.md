# Tasks

## 1. Preparación

- [x] 1.1 Guardar el estado previo de `PROC_GEN_CONTROL_INFORMES` en
  `db-scripts/control_informes_contable/rollback/proc_gen_control_informes_clientes_balance-rollback.sql`. Verificar que sea
  igual a `RDB$PROCEDURE_SOURCE` de DESARROLLO.
- [x] 1.2 Guardar en el scratchpad la línea base en DESARROLLO, antes del cambio: `PROC_GEN_CONTROL_INFORMES` con
  `P_ES_CLIENTE` 0, 1 y 2 (ejercicio 49, cuentas con asientos y la 1656 para pasivos), con filas, documentos y suma de
  cada importe por documento.

## 2. Base de datos

- [x] 2.1 Modificar `PROC_GEN_CONTROL_INFORMES` (una fila por documento, con asientos, CxC y CxP agrupados; en
  clientes, diferencia contra `SALDOS_3RO` sin la excepción de CxC en 0):
  `db-scripts/control_informes_contable/pendientes/proc_gen_control_informes_clientes_balance.sql`.
- [x] 2.2 Comparar contra 1.2 con los mismos parámetros. Verificar que los importes por documento no cambien, que no haya
  documentos repetidos por cuenta (los que no tienen documento siguen por nombre) y que en proveedores y
  pasivos las diferencias solo cambien en los documentos que estaban repetidos.
- [x] 2.3 Control de clientes: verificar que `DIFERENCIA_CUENTAS_POR_COBRAR` sea `CUENTAS_POR_COBRAR - SALDOS_3RO` en todas
  las filas y que `PROC_GET_CONTROL_INFORMES` con `P_VER_DIFERENCIA_CXC_CXP = 1` devuelva las que tienen CxC en 0 y
  balance distinto de 0. Si DESARROLLO no tiene un caso así, verificarlo en 3.2.
  (2026-12-15: DESARROLLO no lo tiene, ningún asiento tiene documento de tercero. Queda para 3.2.)

## 3. Verificación integrada

- [x] 3.1 Testing automatizado (Playwright): `npm test -- specs/_smoke.spec.js -g "control_informes_contable"`. Ya está en
  `playwright/formularios.json`: lo cubre el smoke genérico, sin spec nuevo. Verificar que pase.
- [x] 3.2 Verificación manual en plenitud-prod, con el SP pasado por el desarrollador. Antes del pase, comparar el SP de
  producción con el rollback de 1.1 y guardar esa versión. Después, correr `btnControlClientes` con la cuenta 13050501 y
  corte 30/09/2026. Con los datos del 15/12/2026 se espera: 42.801 filas, 800192105 en una sola fila con diferencia
  5.176.405, 811017000 con diferencia 8.525.536 y una diferencia total de 277.568.246,80.
  Con `chkDiferenciaCxCCxP` marcado, `grillaDiferencias` tiene que incluir 811017000 (CxC 0). El desarrollador confirma.
  (2026-12-15: verificado por SP en plenitud-prod, transacción 3722409, con todos los valores esperados. El desarrollador
  decidió no probarlo desde la pantalla. La versión anterior de producción no se guardó: al revisar, el SP nuevo ya estaba
  aplicado con el script 138.)

## Workflow follow-up

- Explorar los 2.893 documentos con saldo a favor sin causa conocida (258,6 millones).
- A confirmar con contabilidad: asiento C-0101-00001615 y reclasificación de la NC C-0104-00017641 (4.850.000).
