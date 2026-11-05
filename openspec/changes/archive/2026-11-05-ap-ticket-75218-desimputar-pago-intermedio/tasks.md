# Tasks

## 1. Corrección de datos en Plenitud (6 créditos)

- [x] 1.1 Refrescar el respaldo `db-scripts/RevertirMovimientosFondos/rollback/01-corregir-cuotas-prov-plenitud-rollback.sql` justo antes de correr la corrección. Con `firebird-clientes` y `base: "plenitud-prod"`, re-ejecutar la consulta de verificación del encabezado de `01-corregir-cuotas-prov-plenitud.sql`. Si las 17 filas no coinciden con el respaldo (foto 2026-11-05), regenerar los `INSERT`. Verificación: diff de la consulta contra el respaldo sin diferencias.
- [x] 1.2 Correr `db-scripts/RevertirMovimientosFondos/pendientes/01-corregir-cuotas-prov-plenitud.sql` en la base de Plenitud. Lo corre el desarrollador a mano: es una base de cliente y no pasa a `aplicados/`. Probarlo antes en `plenitud-test` o en la copia local `plenitud` con las mismas filas. Verificación: la consulta de verificación da exactamente el "Resultado esperado" del encabezado, y en `1111210176-pagoaproveedores` el proveedor 13455 muestra solo las facturas 0-0000-00000068 (saldo 219.666) y 0-0000-00000069 (saldo 225.488), una vez cada una.

## 2. Corrección de `PROC_DESIMPUTAR_CUOTA_PROV` (DESARROLLO)

- [x] 2.1 Extraer el DDL actual de `PROC_DESIMPUTAR_CUOTA_PROV` en DESARROLLO (`extract_ddl` de `jk3-DESARROLLO`, envuelto en `SET TERM`) a `db-scripts/RevertirMovimientosFondos/rollback/02-PROC_DESIMPUTAR_CUOTA_PROV-rollback.sql`. Verificación: el cuerpo es idéntico al de `RDB$PROCEDURE_SOURCE` en DESARROLLO.
- [x] 2.2 Aplicar `db-scripts/RevertirMovimientosFondos/pendientes/02-PROC_DESIMPUTAR_CUOTA_PROV.sql` en DESARROLLO. Verificación: `RDB$PROCEDURE_SOURCE` contiene `ticket 75218`, la firma sigue con los 5 parámetros `INTEGER` y `PROC_SET_REVERTIR_MOV_FONDO_JK3`/`PROC_SET_SEMICRECUOPROV_JK3` siguen válidos (`RDB$VALID_BLR = 1`).
- [x] 2.3 Probar en DESARROLLO los escenarios del spec `RevertirMovimientosFondos/desimputacion-cuotas-proveedores` llamando `PROC_DESIMPUTAR_CUOTA_PROV` directo (sin `TRANSACCION`) sobre una cuota existente con tres pagos cancelados (crédito 36214, cuota 1: 10.000 = 200 + 250 + 9.550), y restaurarla al terminar con `db-scripts/RevertirMovimientosFondos/datos-prueba/restaurar-cuota-36214-1.sql`. Escenarios: desimputar un pago intermedio, desimputar el segundo, desimputar con el último pendiente y desimputar el último cancelado. Verificación: los montos de `CUOTAS_PROVEEDORES` coinciden con los escenarios y la cuota queda restaurada. Las pruebas por formulario (`RevertirMovimientosFondos`) quedan cubiertas por la verificación en Plenitud (task 1.2) y el smoke (3.1).
- [x] 2.4 Probar la desimputación de un pago intermedio con `TRANSACCION` (camino de `PROC_SET_SEMICRECUOPROV_JK3` / `imputacion_comprobantes_compras`), con filas de prueba en `SEMI_CREDITOS_CUOTAS_PROV` (`TRANSACCION` -75218) que reflejan la cuota de 2.3, borrándolas y restaurando la cuota al terminar. Verificación: `SEMI_CREDITOS_CUOTAS_PROV` de la transacción y `CUOTAS_PROVEEDORES` muestran los mismos pagos y saldos.

## 3. Testing automatizado (Playwright)

- [ ] 3.1 Correr el smoke genérico de los formularios afectados, que ya están en `playwright/formularios.json`: `npm test -- -g "RevertirMovimientosFondos"`, `npm test -- -g "imputacion_comprobantes_compras"` y `npm test -- -g "pagoaproveedores"`. No hace falta un spec puntual. Verificación: los tres en verde (smoke: abre y los controles responden, no es aval funcional).

## Workflow follow-up

- Llevar `02-PROC_DESIMPUTAR_CUOTA_PROV.sql` a Plenitud por el circuito de actualización habitual, comparando antes la versión del cliente (hoy es idéntica a la de DESARROLLO).
- Responder el ticket 75218 con el diagnóstico y la corrección aplicada, y archivar el change.
