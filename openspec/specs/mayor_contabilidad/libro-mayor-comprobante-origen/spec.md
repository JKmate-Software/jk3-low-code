# mayor_contabilidad/libro-mayor-comprobante-origen Specification

## Purpose

Define qué número de comprobante informa `LIST_REPORTE_MAYOR` (Libro Mayor de `mayor_contabilidad`)
en la columna `NRO_COMPROBANTE` de cada renglón: el del comprobante de módulo o de fondos que generó
el asiento contable.

## Requirements

### Requirement: Comprobante de origen del asiento en el Libro Mayor

`LIST_REPORTE_MAYOR` SHALL devolver en `NRO_COMPROBANTE`, para cada renglón, el número del
comprobante que generó el asiento contable del renglón (`ASIENTOS.COD_ASIENTO`), con este orden de
búsqueda, igual en las dos ramas del SP (`SALDOS_INCLUIDOS = 1` y cualquier otro valor):

1. La fila de `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE = ASIENTOS.COD_ASIENTO`: su
   `NRO_COMPROBANTE` o, si está vacío, el `NRO_COMPROBANTE` de `COMPROBANTES_PROVEEDORES` referido por
   su `COD_COMPROBANTE_PROVEEDOR`.
2. Si no hay, la fila de `MOVIMIENTOS_FONDOS` con `COD_ASIENTO_CONTABLE = ASIENTOS.COD_ASIENTO`: su
   `NRO_COMPROBANTE`.
3. Si no hay ninguna, `NULL`.

El SP MUST NOT usar `ASIENTOS_MODULOS.COD_ASIENTO` para relacionar el comprobante con el asiento
contable. La firma, las demás columnas, el orden de las filas y los saldos MUST NOT cambiar.

#### Scenario: Asiento generado desde un módulo

- **WHEN** se ejecuta `SELECT * FROM LIST_REPORTE_MAYOR(...)` sobre DESARROLLO con
  `ACODDATOEJERCICIO = 33`, un rango de asientos y fechas que incluye el asiento 6659 (30/11/2020)
  y `SALDOS_INCLUIDOS` en 1 o en 0
- **THEN** todas las filas del asiento 6659 traen `NRO_COMPROBANTE = 'A-0131-00000402'`, el
  `NRO_COMPROBANTE` de su única fila de `ASIENTOS_MODULOS` por `COD_ASIENTO_CONTABLE`

#### Scenario: Asiento generado desde un movimiento de fondos

- **WHEN** se ejecuta `LIST_REPORTE_MAYOR` sobre DESARROLLO con `ACODDATOEJERCICIO = 33` y un
  rango que incluye el asiento 6744 (31/12/2020), con `SALDOS_INCLUIDOS` en 1 o en 0
- **THEN** todas las filas del asiento 6744 traen `NRO_COMPROBANTE = 'A-0001-00000704'`, el
  `NRO_COMPROBANTE` de su única fila de `MOVIMIENTOS_FONDOS` por `COD_ASIENTO_CONTABLE`

#### Scenario: Asiento resumen con varios comprobantes

- **WHEN** el asiento tiene más de una fila en `ASIENTOS_MODULOS` o en `MOVIMIENTOS_FONDOS` por
  `COD_ASIENTO_CONTABLE` (por ejemplo, en DESARROLLO el asiento 6453 del ejercicio 33 resume unos
  330 movimientos de fondos de diciembre de 2020)
- **THEN** `NRO_COMPROBANTE` trae el número de una de esas filas (`FIRST 1`, sin orden definido),
  siempre de un comprobante de ese asiento y nunca de otro

#### Scenario: Pago a proveedor de Flores (caso del ticket)

- **WHEN** en Flores se lista el Libro Mayor de la cuenta Banco Macro del 21/10/2026
- **THEN** el renglón del asiento 18107964 ("Pago a Proveedor COD: 9368 | BOBADILLA…") muestra
  `NRO_COMPROBANTE = 'P-0001-00002267'` (movimiento de fondos 937998)

#### Scenario: Asiento manual

- **WHEN** se ejecuta `LIST_REPORTE_MAYOR` sobre DESARROLLO para el asiento 6697 (ejercicio 33),
  que no tiene fila en `ASIENTOS_MODULOS` ni en `MOVIMIENTOS_FONDOS` por `COD_ASIENTO_CONTABLE`
- **THEN** sus filas traen `NRO_COMPROBANTE` en `NULL`

#### Scenario: Coincidencia casual de códigos

- **WHEN** existe una fila de `ASIENTOS_MODULOS` cuyo `COD_ASIENTO` es igual al `COD_ASIENTO` de un
  asiento contable con el que no está relacionada (su `COD_ASIENTO_CONTABLE` es otro)
- **THEN** el renglón de ese asiento contable no muestra el `NRO_COMPROBANTE` de esa fila
