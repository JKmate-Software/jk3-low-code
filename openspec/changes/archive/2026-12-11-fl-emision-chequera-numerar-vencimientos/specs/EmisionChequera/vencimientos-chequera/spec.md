# Spec Delta

## ADDED Requirements

### Requirement: Vencimientos en el comprobante impreso
Al imprimir un cupón emitido con vencimientos, `PROC_ASIG_NROCOMP_PREIMPPREJK3` SHALL asignarles a sus filas de `PRE_VENCIMIENTOS_COMPROBANTES` el mismo `COD_TALONARIO` y `NRO_COMPROBANTE` que al precomprobante, para que `PREIMP_ACTUALIZAR_COMPROBANTES` los copie a `VENCIMIENTOS_COMPROBANTES` con la misma fecha, orden y recargo.

#### Scenario: Cupón impreso con dos vencimientos
- **WHEN** desde `abm/ImpresionComprobantes` se imprime un precomprobante cuyo `COD_PREIMPRESION` tiene dos filas en `PRE_VENCIMIENTOS_COMPROBANTES` (`ORDEN` 1 y 2)
- **THEN** `VENCIMIENTOS_COMPROBANTES` tiene dos filas con el `COD_TALONARIO` y el `NRO_COMPROBANTE` asignados, `ORDEN` 1 y 2, y la `FECHA_VENCIMIENTO` y el `RECARGO` de cada fila de `PRE_VENCIMIENTOS_COMPROBANTES`

#### Scenario: Precomprobante sin vencimientos
- **WHEN** se imprime un precomprobante sin filas en `PRE_VENCIMIENTOS_COMPROBANTES`
- **THEN** se numera y se registra igual que antes, sin filas en `VENCIMIENTOS_COMPROBANTES` y sin error

#### Scenario: Varios precomprobantes en una impresión
- **WHEN** se imprimen juntos varios precomprobantes seleccionados de la misma transacción
- **THEN** los vencimientos de cada uno quedan en `VENCIMIENTOS_COMPROBANTES` con el número de su propio comprobante, sin mezclarse
