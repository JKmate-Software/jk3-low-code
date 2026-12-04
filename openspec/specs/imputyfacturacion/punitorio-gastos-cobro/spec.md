# imputyfacturacion/punitorio-gastos-cobro Specification

## Purpose

Definir cómo quedan el punitorio (moratoria) y los gastos de cobranza que el cajero carga en Imputación y Facturación
(`abm/imputyfacturacion`) al cobrar una cuota sin factura previa: en la cuota, en la factura que emite el cobro y en el
cargo del cobrador.

## Requirements

### Requirement: Punitorio y gastos grabados en la cuota
Al cobrar una cuota sin factura previa (`SEMI_PAGOS_MOSTRADOR.NRO_COMPROBANTE_FACTURACION` NULL) en un cobro sin nota
de débito, `PROC_PROCESAR_PAGOS_YF`
SHALL grabar en el pago cobrado de `CUOTAS_PERIODICAS` (o `CUOTAS`) el punitorio y los gastos cubiertos por lo cobrado,
y la cuota SHALL quedar con `MONTO` sin ellos y `TOTAL` igual a lo cobrado más el descuento.

#### Scenario: Cobro total con moratoria (caso del ticket 75522)
- **WHEN** se cobra completa una cuota periódica sin factura de `MONTO` 23500 con `PUNITORIO` 1500 en `SEMI_PAGOS_MOSTRADOR` y `CANCELA` 25000
- **THEN** el pago cobrado de `CUOTAS_PERIODICAS` queda con `MONTO` 23500, `PUNITORIO` 1500 y `TOTAL` 25000

#### Scenario: Cobro total con gastos de cobranza
- **WHEN** se cobra completa una cuota periódica sin factura con `GASTOS` G en `SEMI_PAGOS_MOSTRADOR`
- **THEN** el pago cobrado de `CUOTAS_PERIODICAS` queda con `GASTOS` G

#### Scenario: Varias cuotas con punitorio distinto
- **WHEN** se cobran completas en la misma corrida dos cuotas sin factura con `PUNITORIO` 1500 y 800
- **THEN** cada pago cobrado queda con su propio `PUNITORIO` (1500 y 800)

#### Scenario: Cuotas agrupadas
- **WHEN** se cobran completas con `PAGRUPAR_CUOTAS = 1` varias cuotas periódicas sin factura con punitorio
- **THEN** cada pago cobrado de `CUOTAS_PERIODICAS` queda con su `PUNITORIO`

#### Scenario: Cuota de crédito
- **WHEN** se cobra completa una cuota de crédito sin factura con `PUNITORIO` P
- **THEN** el pago cobrado de `CUOTAS` queda con `PUNITORIO` P

### Requirement: Tope por cuota en pago parcial
En un pago parcial de una cuota sin factura previa, el punitorio y los gastos grabados en el pago cobrado SHALL ser los
que cubre su `CANCELA`: primero los gastos (hasta `CANCELA`) y después el punitorio (hasta `CANCELA` menos esos gastos).

#### Scenario: Cancela no alcanza a cubrir el punitorio
- **WHEN** se cobra en parte una cuota sin factura con `GASTOS` 0, `PUNITORIO` 1500 y `CANCELA` 1000
- **THEN** el pago cobrado queda con `PUNITORIO` 1000

#### Scenario: Pago parcial con punitorio cubierto
- **WHEN** se cobra en parte una cuota sin factura con `PUNITORIO` 1500 y `CANCELA` 10000
- **THEN** el pago cobrado queda con `PUNITORIO` 1500
- **AND** el pago pendiente nuevo sigue el requirement "Saldo pendiente igual a total menos cancelado menos descuento" de `imputyfacturacion/pago-parcial-con-descuento`

### Requirement: Punitorio y gastos en línea propia de la factura
La factura que emite el cobro SHALL llevar el punitorio como línea de `DET_COMPROBANTES_GASTOS` con el gasto de moratorio
(`COD_GASTO`) y los gastos de cobranza como línea con el artículo de gastos del perfil; las líneas de la cuota SHALL ir
por lo cobrado más el descuento menos ese punitorio y esos gastos. El total de la factura no cambia.

#### Scenario: Factura del caso del ticket
- **WHEN** se cobra completa la cuota de 23500 con `PUNITORIO` 1500 y `CANCELA` 25000
- **THEN** la factura lleva líneas de la cuota por 23500 y una línea de `DET_COMPROBANTES_GASTOS` por 1500
- **AND** el total de la factura es 25000

#### Scenario: Falta la categoría de moratorio
- **WHEN** se cobra una cuota sin factura con punitorio mayor a 0, sin `COD_GASTO` en la llamada y sin categoría de gasto en el perfil (`DET_PERFIL_CAT_GASTOS`)
- **THEN** `setProcesarPagosYF` devuelve `RESULTADO` 0 con un `ERROR` que indica que falta la categoría de gasto de moratorio, antes de cualquier escritura
- **AND** no se graba nada del cobro (ni movimiento de fondos, ni factura, ni cuotas)

#### Scenario: Falta el artículo de gastos de cobranza
- **WHEN** se cobra una cuota sin factura con gastos de cobranza mayores a 0 y el perfil de imputación no tiene `COD_ARTICULO_GASTOS_COBRANZA`
- **THEN** `setProcesarPagosYF` devuelve `RESULTADO` 0 con un `ERROR` que indica que el perfil no tiene artículo de gastos de cobranza, antes de cualquier escritura
- **AND** no se graba nada del cobro

### Requirement: Recargos en el cargo del cobrador
Para cada cuota sin factura previa de un cobro sin nota de débito, `PROC_PROCESAR_PAGOS_YF` SHALL imputar en el cargo de
la factura (`DET_COMPROBANTES_CARGOS`) lo cobrado menos punitorio y gastos, y SHALL cargar ese punitorio y esos gastos en
`RECARGOS` del mismo cargo.

#### Scenario: Cargo del caso del ticket
- **WHEN** se cobra completa la cuota de 23500 con `PUNITORIO` 1500 y la factura está en un cargo de cobrador
- **THEN** el cargo de la factura queda con `IMPORTE_IMPUTADO` incrementado en 23500 y `RECARGOS` incrementado en 1500

### Requirement: Rama de nota de débito sin cambios
Los cobros de cuotas con factura previa, y los que generan nota de débito, SHALL comportarse igual que antes de este
change: `PROC_PROCESAR_PAGOS_YF_GENND`, `PROC_PROCESAR_PAGOS_YF_GENNDCOM` y el interés prorrateado de `PRJ_TEPIC` no
cambian.

#### Scenario: Cuota con factura previa y punitorio
- **WHEN** se cobra una cuota con factura previa y punitorio
- **THEN** se emite la nota de débito y se graban la cuota y los cargos igual que con la versión anterior de `PROC_PROCESAR_PAGOS_YF`

#### Scenario: Cobro con "Generar nota de crédito" y punitorio
- **WHEN** se cobra con `GENERA_NOTA_CRED = 1` una cuota sin factura previa con punitorio (el cobro queda con nota de débito)
- **THEN** la factura, la cuota y los cargos quedan igual que con la versión anterior de `PROC_PROCESAR_PAGOS_YF` (limitación conocida, fuera de alcance)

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
