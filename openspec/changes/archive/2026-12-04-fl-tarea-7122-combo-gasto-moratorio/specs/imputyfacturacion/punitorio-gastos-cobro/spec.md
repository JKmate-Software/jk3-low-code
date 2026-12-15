# Spec Delta

## ADDED Requirements

### Requirement: Gasto de moratorio existente
Con punitorio en el cobro, `PROC_PROCESAR_PAGOS_YF` SHALL exigir que `COD_GASTO` sea un gasto existente en `GASTOS` y
SHALL rechazar un `COD_GASTO` inexistente antes de cualquier escritura, en la rama de factura y en la de nota de débito.

#### Scenario: Gasto de moratorio inexistente
- **WHEN** se cobra con punitorio mayor a 0 en alguna cuota seleccionada de `SEMI_PAGOS_MOSTRADOR` y `COD_GASTO` no existe en `GASTOS` (por ejemplo, el código de una categoría sin gasto con ese código)
- **THEN** `setProcesarPagosYF` devuelve `RESULTADO` 0 con un `ERROR` que indica que el gasto de moratorio no existe, antes de cualquier escritura
- **AND** no se graba nada del cobro (ni movimiento de fondos, ni factura, ni nota de débito, ni cuotas)

#### Scenario: Gasto inexistente sin punitorio
- **WHEN** se cobra sin punitorio en ninguna cuota seleccionada y `COD_GASTO` no existe en `GASTOS`
- **THEN** el cobro se procesa igual que antes de este change (`COD_GASTO` no se usa)

#### Scenario: Gasto existente
- **WHEN** se cobra con punitorio y `COD_GASTO` existe en `GASTOS`
- **THEN** el cobro sigue el requirement "Punitorio y gastos en línea propia de la factura" con ese gasto
