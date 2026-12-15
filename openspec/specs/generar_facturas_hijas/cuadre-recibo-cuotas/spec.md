# generar_facturas_hijas/cuadre-recibo-cuotas Specification

## Purpose

Garantiza que un recibo de cobro de cuotas de crédito con pago parcial y descuento cuadre con lo imputado, para que
Generar facturas hijas (`abm/generar_facturas_hijas`) pueda listarlo y facturarlo.

## Requirements

### Requirement: Cuota partida con descuento cuadra con su recibo
Cuando una cuota de crédito (`CUOTAS`) se paga en parte con descuento D y efectivo C, el pago saldado del recibo
SHALL tener `MONTO = CAPITAL = C + D` y el pago pendiente nuevo SHALL tener el resto de la cuota menos `C + D`. Así
`MOVIMIENTOS_FONDOS.TOTAL` coincide (±0,5) con la suma que compara `LIST_FACTHIJAS_A_GENERAR`.

#### Scenario: Recibo corregido deja de salir "Con Dif"
- **WHEN** se aplica `db-scripts/generar_facturas_hijas/aplicados/20261118-correccion-cuotas-con-dif.sql` en
  tepic-prod y se lista Generar facturas hijas con un rango que incluya el recibo R-0001-00016876
  (`COD_MOVIMIENTO_FONDO` 714921)
- **THEN** `LIST_FACTHIJAS_A_GENERAR` devuelve el recibo con su `COD_MOVIMIENTO_FONDO` y sin el prefijo "Con Dif"

#### Scenario: La consulta de detección queda vacía
- **WHEN** se corre en tepic-prod, después de la corrección, la consulta de detección del grupo 0 de
  `docs/explorations/tarea-6768-con-dif-facturas-hijas-analisis.md`
- **THEN** no devuelve filas

### Requirement: La corrección conserva el total de la cuota
La corrección SHALL mover X (la diferencia del recibo) entre el pago saldado y el pago pendiente de la misma cuota,
sin cambiar la suma de `MONTO` de la cuota, sin tocar el pago de la NC y sin tocar pagos con movimiento de fondos
posterior, rendición o factura hija.

#### Scenario: Suma de la cuota sin cambios
- **WHEN** se corrige el crédito 132241, cuota 31 (pago 1 saldado 27,149; pago 3 pendiente 505,901; X = 1,281)
- **THEN** el pago 1 queda con `MONTO = CAPITAL = 28,430`, el pago 3 con `MONTO = CAPITAL = 504,620`, y la suma
  de `MONTO` de la cuota sigue en 533,05

#### Scenario: Fila que ya no coincide aborta el lote
- **WHEN** un pago del lote ya no tiene el `MONTO`/`CAPITAL` esperado, o su pago pendiente tiene
  `COD_MOVIMIENTO_FONDO` o `FECHA_RENDICION`
- **THEN** el `EXECUTE BLOCK` de ese lote lanza `EXC_REG_BLOQUEADO_MODIFICACION` con el crédito, cuota y pago, y no
  deja ningún cambio de ese lote

### Requirement: Casos fuera de la corrección automática
La corrección SHALL limitarse a los 85 recibos del grupo 0 del análisis. Los recibos de los grupos 1 a 4 SHALL
quedar sin cambios, y "Con Dif" hasta que se analicen aparte.

#### Scenario: Pendiente ya cobrado
- **WHEN** se aplica la corrección y el recibo 719395 tiene la cuota 36 del crédito 145732 con el pendiente
  cobrado por el recibo 720514
- **THEN** los pagos de la cuota 36 no cambian y el recibo 719395 sigue saliendo "Con Dif"
