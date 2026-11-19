# Tasks

## 1. Corrección de datos en producción (Tepic, a mano)

- [ ] 1.1 Respaldo: correr en producción de Tepic el `SELECT` de verificación del encabezado de `db-scripts/RevertirMovimientosFondos/pendientes/6679-01-corregir-traslados-revertidos-tepic.sql`, comparar con `db-scripts/RevertirMovimientosFondos/rollback/6679-01-corregir-traslados-revertidos-tepic-rollback.sql` (foto de la copia del 2026-10-13, 18 filas) y agregar al rollback las filas que falten. Verificación: el rollback tiene un `UPDATE` por cada fila que devuelve la verificación.
- [ ] 1.2 Corrección: el desarrollador corre `db-scripts/RevertirMovimientosFondos/pendientes/6679-01-corregir-traslados-revertidos-tepic.sql` a mano en producción de Tepic, dentro de una transacción. Verificación: la cantidad de filas actualizadas coincide con la verificación de 1.1, y al repetir el `SELECT` de verificación da 0 filas antes del `COMMIT`. El agente no lo ejecuta y el script no pasa a `aplicados/`.

## 2. Reversión libera las cuotas trasladadas (DESARROLLO)

- [x] 2.1 Respaldo del SP actual en `db-scripts/RevertirMovimientosFondos/rollback/6679-02-proc_set_revertir_mov_fondo_jk3-rollback.sql` (ya extraído con `extract_ddl`). Verificación: antes de aplicar 2.2, volver a extraer el DDL y confirmar que no cambió desde el respaldo.
- [x] 2.2 Aplicar `db-scripts/RevertirMovimientosFondos/pendientes/6679-02-proc_set_revertir_mov_fondo_jk3.sql` en DESARROLLO (`CREATE OR ALTER PROCEDURE PROC_SET_REVERTIR_MOV_FONDO_JK3`, misma firma, con los cuatro `UPDATE` después de `PROC_SET_REVERTIR_MOV_FOCUO_JK3`). Verificación: `extract_ddl` de `PROC_SET_REVERTIR_MOV_FONDO_JK3` muestra los cuatro `UPDATE` y los parámetros de entrada y salida no cambiaron.
- [ ] 2.3 Probar en DESARROLLO un traslado de anticipo de cliente con cuotas y cuotas periódicas (`PROC_GEN_MOV_TRASL_ANT_CLI_JK3`), revertirlo desde `RevertirMovimientosFondos`. Verificación: las cuotas quedan con `COD_MOVIMIENTO_TRAS_ANT` en `NULL` y vuelven a aparecer para trasladar.
- [ ] 2.4 Probar un traslado de anticipo de proveedor y un traslado de IVA de compras (`PROC_GEN_MOVI_FONDOS_IVA_TRAS`) y revertirlos. Verificación: `CUOTAS_PROVEEDORES.COD_MOVIMIENTO_TRAS_ANT` y `COD_MOVIMIENTO_TRAS_IVA` quedan en `NULL` y se pueden volver a trasladar.
- [ ] 2.5 Revertir un cobro común y el anticipo original de un traslado vigente. Verificación: ninguna cuota cambia su `COD_MOVIMIENTO_TRAS_ANT` ni su `COD_MOVIMIENTO_TRAS_IVA`, y la reversión termina con `RESULTADO = 1` como antes.

## 3. Testing automatizado (Playwright)

- [ ] 3.1 `RevertirMovimientosFondos` ya está en `playwright/formularios.json`: el smoke genérico lo cubre y no hay spec que escribir. Correr `npm test -- -g "RevertirMovimientosFondos"` desde la toolchain de `playwright/` y verificar que pasa (solo confirma que el formulario abre: el circuito se verifica en 2.3-2.5).

## Workflow follow-up

- Pasar `PROC_SET_REVERTIR_MOV_FONDO_JK3` a Tepic por el circuito habitual de migraciones.
- Archivar el change con `jkmate-archive`.
