## Context

`PROC_GET_INVENTARIO_MANZANA` tiene la misma versión en Tepic y en DESARROLLO (el 2026-11-12 el
desarrollador copió a DESARROLLO la de Tepic producción): la del change
`2026-09-14-rg-fix-calculo-libres-inventario-manzana`, que cuenta los libres por
`ESTADOS_PARCELA.DISPONIBLE_VENTA = 1` según el estado actual, sin fecha. Antes, DESARROLLO tenía la
versión por resta (`LIBRES_TOTAL = CAPACIDAD_TOTAL - VENDIDAS_TOTAL`).

Ninguno de los dos criterios es correcto solo: la resta cuenta como libres ~470 parcelas no vendibles sin contrato
(en `tepic-or-test`: 252 VENDEIDA A VERIFICAR MIG, 196 PROPIEDAD OCUPADA, 11 JURIDICO-OCUPADA y 4
RESERVAS ESPECIALES sin contrato vigente), y el estado actual ignora la fecha de corte (ver
proposal.md - Why).

`HIST_ESTADOS_PARCELAS` no sirve para reconstruir el estado a una fecha: tiene 311 filas en toda la
base de Tepic y ninguna de ETERNIDAD.

Datos verificados en `tepic-or-test` (2026-11-12): `CONTRATOS.FECHA` y `FECHA_BAJA` son `DATE`;
`ESTADOS_PARCELA.PERMANENTE` y `DISPONIBLE_VENTA` existen también en DESARROLLO. Un precontrato
capturado y no posteado (`PRE_CONTRATOS.FECHA_POSTEO IS NULL`) deja la parcela en RESERVADA VENTA
(estado 8, `PERMANENTE = 0`) sin contrato.

## Goals / Non-Goals

**Goals:**
- Libres a la fecha de corte, sin perder la exclusión de estados permanentes no vendibles.
- Misma firma del SP: ningún consumidor necesita cambios.
- Una sola versión del SP para DESARROLLO y Tepic.

**Non-Goals:**
- Agregar una columna "no disponibles por otro motivo" para que capacidad − vendidas − libres cierre
  a la vista. Cambia la firma y el layout del reporte, y el cliente no lo pidió.
- Corregir datos inconsistentes (15 parcelas LIBRE con contrato vigente y 3 PROPIEDAD VENDIDA sin
  contrato en Tepic): es tarea de soporte.
- Reconstruir el historial de estados de parcela.

## Decisions

1. **Regla de libres al corte = "sin contrato vigente al corte" + "estado que no la excluye al
   corte"**. Condición 1 es el complemento exacto del `EXISTS` de `VENDIDAS_TOTAL`, así vendidas y
   libres nunca se superponen. Condición 2 deja pasar el estado disponible, los estados temporales y
   las parcelas cuyo estado se explica por un contrato posterior al corte.
   - *Alternativa descartada: volver a la resta.* Reabre el bug del 14/09 (ALCATRAZ 26 en vez de 7).
   - *Alternativa descartada: usar `HIST_ESTADOS_PARCELAS`.* No tiene datos suficientes.
2. **Estados temporales por `PERMANENTE = 0`, no por código de estado**. Evita fijar el código 8 y
   cubre otros estados temporales que defina cada cliente.
3. **Contrato posterior sin filtrar `IMPORTE_PARCELA` ni baja**. Cualquier contrato con
   `FECHA > P_FECHA_CORTE` explica que la parcela no esté disponible hoy. Si ese contrato se dio de
   baja, la parcela normalmente volvió a un estado disponible y entra por la condición (a).
4. **Mismo cuerpo set-based por manzana**: dos `SELECT COUNT(*)` (total y construidas) con la misma
   condición, dentro del `FOR` existente. No se agrega un SP privado: la condición es corta y la
   usan solo dos consultas del mismo SP.
5. **El script se escribe completo como `CREATE OR ALTER`** con el texto final. El respaldo sale de
   DESARROLLO (versión por estado actual, igual a Tepic producción).

## Risks / Trade-offs

- [Una parcela que pasó a un estado permanente no vendible después del corte, sin contrato, se
  excluye también al corte] → Sin historial no se puede saber. Es poco frecuente (ocupación sin
  contrato o bloqueo jurídico). Queda documentado en la spec.
- [Una reserva temporal vigente al corte se cuenta como libre] → Es correcto para el negocio: una
  reserva de 3 días no es una venta.
- [Rendimiento: el `NOT EXISTS` + `EXISTS` por parcela] → Mismo patrón que `VENDIDAS_TOTAL`, sobre
  índices de `CONTRATOS_PARCELAS.COD_PARCELA`. Se mide en la verificación con `P_COD_MANZANA = NULL`.

## Migration Plan

1. Respaldo de la versión actual de DESARROLLO en
   `db-scripts/inventario_jardines/rollback/inventario-libres-fecha-corte-rollback.sql`.
2. `jkmate-apply` aplica `pendientes/inventario-libres-fecha-corte.sql` en DESARROLLO, con
   confirmación del desarrollador.
3. Verificación en Tepic: el desarrollador corre el mismo script en `tepic-or-test` (a mano, fuera del
   flujo de `db-scripts/`) o espera la migración, y compara ETERNIDAD y ALCATRAZ.
4. Al archivar, `jkmate-archive` sube el DDL al repositorio de migraciones.

Rollback: aplicar el respaldo en DESARROLLO. Como es la misma versión que Tepic producción, el mismo
respaldo sirve para revertir en Tepic.
