# Tasks

Base destino: **DESARROLLO** (`firebird-desarrollo`), flujo normal `pendientes/` -> `aplicados/`. A tepic-prod
llega por el repositorio de migraciones al archivar (design.md D2).

## 1. SP de traslado

- [ ] 1.1 Antes de aplicar, guardar la salida de `PROC_GEN_SEMI_MOVIMIENTOS_TRAS('2026-09-01', '2026-11-30', NULL, 1)`
      y la de `PENDIENTES` = 0 (cantidad de filas y suma de `MONTO_PAGADO` por `FILTRO`, leídas de
      `SEMI_MOVIMIENTOS_TRAS`), como línea de base de la spec "Sin regresión en tipos sin la marca".
- [ ] 1.2 Verificar que el fuente de los tres SP en DESARROLLO sigue igual a
      `db-scripts/traslados_iva_compras/rollback/traslado_iva_no_computable-rollback.sql` (extract_ddl). Aplicar
      `db-scripts/traslados_iva_compras/pendientes/traslado_iva_no_computable.sql` (tres `CREATE OR ALTER`, en
      orden) y verificar en `RDB$PROCEDURE_PARAMETERS` que las firmas no cambiaron.
- [ ] 1.3 Repetir 1.1 y verificar que las filas y los montos coinciden (ningún tipo tiene todavía
      `IVA_NO_COMPUTABLE` = 1).

## 2. Prueba del pago mixto en DESARROLLO

- [ ] 2.1 Correr `db-scripts/traslados_iva_compras/datos-prueba/traslado_iva_no_computable_pago_mixto.sql`
      (pasos 0 a 2): 22606 queda en 10432 y 22607 en el tipo 'TFCN', ambas sin traslado en el pago 718337.
- [ ] 2.2 `SELECT * FROM PROC_GET_CUENTAS_A_TRASLADAR(718337, '2026-11-12')`: solo devuelve importes de 22606.
      `PROC_GEN_SEMI_MOVIMIENTOS_TRAS('2026-11-12', '2026-11-12', NULL, 1)`: en `SEMI_MOVIMIENTOS_TRAS` está
      22606 y no 22607.
- [ ] 2.3 Generar el traslado del pago 718337 desde `abm/traslados_iva_compras` en DESARROLLO (Listar con
      "Pendientes" del 12/11/2026, seleccionar y Generar) y verificar que la cuota de 22606 queda con
      `COD_MOVIMIENTO_TRAS_IVA` y la de 22607 en nulo, y que el total del movimiento de traslado es el IVA de
      22606. Revertir ese traslado desde RevertirMovimientosFondos y correr la limpieza (paso 3 del script de
      datos de prueba).

## Testing automatizado (Playwright)

Sin cambios estructurales en `abm/traslados_iva_compras`. Si el formulario está en
`playwright/formularios.json`, lo cubre el smoke genérico (`npm test -- -g "traslados_iva_compras"`); si no
está, este change no lo agrega. El smoke no valida importes: la verificación funcional es la de los grupos 1 y 2.

## Workflow follow-up

- Archivar con `jkmate-archive` y subir la migración de los tres SP al repositorio central, para que lleguen a
  tepic-prod. Avisar al desarrollador cuando estén en tepic-prod: desbloquea la task 3.1 de
  `apt-tarea-6831-diot-comprobante-construccion`.
