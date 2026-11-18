# imputyfacturacion/pago-parcial-con-descuento Specification

## Purpose

Definir cómo queda una cuota, de crédito (`CUOTAS`) o periódica (`CUOTAS_PERIODICAS`), cuando Imputación y Facturación
(`abm/imputyfacturacion`) la cobra en parte y con descuento. Cubre el pago saldado, el pago pendiente nuevo y su
coherencia con la NC o la factura que lleva el descuento.

## Requirements

### Requirement: Saldo pendiente igual a total menos cancelado menos descuento
En un pago parcial (`SEMI_PAGOS_MOSTRADOR.CANCELA` menor que capital + interés + gastos + punitorio - descuento),
`PROC_PROCESAR_PAGOS_YF` SHALL dejar un pago pendiente nuevo por capital + interés + gastos + punitorio - descuento -
cancela. Vale para `CUOTAS` y `CUOTAS_PERIODICAS`, con cualquier valor de `GENERA_NOTA_CRED`.

#### Scenario: Crédito facturado, descuento en NC
- **WHEN** se imputa la cuota 32 del crédito 131442 (534,56, factura C-0001-00131442) con cancela 300, descuento 26,73 y `GENERA_NOTA_CRED = 0`
- **THEN** la cuota tiene un pago pendiente nuevo por 207,83
- **AND** se emite una NC por 26,73

#### Scenario: Cuota periódica sin factura, descuento en la factura
- **WHEN** se imputa una cuota periódica sin factura de total T con cancela C, descuento D (C < T - D) y `GENERA_NOTA_CRED = 0`
- **THEN** el pago pendiente nuevo de `CUOTAS_PERIODICAS` es T - C - D
- **AND** la factura nueva lleva D en `DET_COMPROBANTES_DESCUENTOS` y no se emite NC

#### Scenario: Cuota periódica sin factura, descuento en NC
- **WHEN** se imputa una cuota periódica sin factura de total T con cancela C, descuento D (C < T - D) y `GENERA_NOTA_CRED = 1`
- **THEN** el pago pendiente nuevo es T - C - D
- **AND** la NC por D se emite después de la factura

#### Scenario: Pago parcial sin descuento
- **WHEN** se imputa en parte una cuota (de crédito o periódica) sin descuento
- **THEN** el pago saldado y el pago pendiente nuevo quedan igual que con la versión anterior de `PROC_PROCESAR_PAGOS_YF`

### Requirement: Pago saldado cubre cancela más descuento
El pago saldado de la cuota SHALL quedar por cancela - punitorio - gastos + descuento sobre capital más interés. Así,
pago saldado + pago pendiente = total de la cuota, y lo cobrado más la NC o el descuento de la factura cubren el pago
saldado.

#### Scenario: Partición de un crédito
- **WHEN** se imputa la cuota 32 del crédito 131442 (534,56) con cancela 300 y descuento 26,73
- **THEN** el pago saldado en `CUOTAS` tiene `MONTO` 326,73 y el pendiente 207,83
- **AND** la suma de los dos es 534,56

#### Scenario: Partición de una cuota periódica con descuento en NC
- **WHEN** se imputa en parte una cuota periódica de total T con cancela C, descuento D y `GENERA_NOTA_CRED = 1`
- **THEN** pago saldado + pago pendiente = T (no T + D)

### Requirement: Descuento del pago parcial coherente con la NC
Cuando el descuento va en la NC (cuota facturada, o `GENERA_NOTA_CRED = 1`), la NC SHALL acreditar el mismo importe
que se descontó de la cuota. Los pagos de la cuota quedan así: el saldado, con `DESCUENTO = 0`; el de la NC, con el
descuento; y el pendiente nuevo, sin descuento.

#### Scenario: Crédito facturado con pago parcial
- **WHEN** se imputa la cuota 32 del crédito 131442 con cancela 300 y descuento 26,73
- **THEN** la NC es por 26,73 y existe el pago de la NC con `DESCUENTO = 26,73`
- **AND** 534,56 - 300 - 26,73 coincide con el pago pendiente nuevo

### Requirement: Checkbox de NC por descuento identificable
El formulario `abm/imputyfacturacion` SHALL mostrar como "Generar nota de crédito" el único checkbox que manda
`GENERA_NOTA_CRED` a `setProcesarPagosYF` (control 11228, `chkGeneraNotaCredito`), y SHALL NOT mostrar otro checkbox
de NC que no tenga efecto.

#### Scenario: Checkbox tildado
- **WHEN** el cajero tilda "Generar nota de crédito" y registra un cobro
- **THEN** `PROC_PROCESAR_PAGOS_YF` recibe `GENERA_NOTA_CRED = 1`

#### Scenario: Sin checkboxes engañosos
- **WHEN** se abre el formulario
- **THEN** no aparece el texto "Generar nota de débito" en el control 11228
- **AND** el control 11230 (`CONTROL_FORM_11231`) no se muestra
