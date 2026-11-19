# nc-descuento-prorrateo-conceptos Specification

## Purpose

Definir cómo Imputación y Facturación (`abm/imputyfacturacion`) arma la nota de crédito por el descuento otorgado
en las cuotas: contra qué factura de origen, cómo se reparte el importe entre sus conceptos respetando su
configuración impositiva y cómo se combina con la factura según "Genera nota de crédito".

## Requirements

### Requirement: Descuento proporcional a los conceptos de la factura de origen
Para cada factura de origen, `PROC_PROCESAR_PAGOS_YF_GENNC` SHALL repartir el descuento de sus cuotas
(`SUM(SEMI_PAGOS_MOSTRADOR.DESCUENTO)`, importe con impuestos) entre las líneas de `DET_COMPROBANTES` de esa
factura con `TOTAL > 0`, en proporción al `TOTAL` de cada línea. La NC MUST llevar una línea por concepto con su
`COD_ARTICULO`.

#### Scenario: Factura de origen con dos conceptos
- **WHEN** se imputa con descuento 125,27 una cuota de la factura F-0001-90003103 (ATAU-4200 por 14.725,00 y SERV-0007 por 16.340,00)
- **THEN** la NC tiene dos líneas en `DET_COMPROBANTES`: ATAU-4200 por 59,38 y SERV-0007 por 65,89
- **AND** la suma de las líneas es 125,27

#### Scenario: Factura de origen con un solo concepto
- **WHEN** la factura de origen tiene una sola línea con `TOTAL > 0`
- **THEN** la NC tiene una sola línea, con el artículo de esa línea y el descuento completo

#### Scenario: Líneas en cero o negativas de la factura de origen
- **WHEN** la factura de origen tiene líneas de `DET_COMPROBANTES` con `TOTAL <= 0`
- **THEN** esas líneas no reciben descuento ni se usan para calcular la proporción

### Requirement: Impuestos de cada línea según su concepto
Cada línea de la NC SHALL calcular sus impuestos con la configuración del artículo de esa línea y la categoría de
IVA del cliente, a través de `PROC_INSERT_DETALLE_COMPROBANTE` (que usa `JKMT_TOTAL_IMP_ART`), con impuestos
redondeados a 2 decimales.

#### Scenario: Factura de origen con concepto gravado y concepto exento
- **WHEN** la factura de origen tiene un concepto gravado al 16 % y otro exento
- **THEN** la línea del concepto gravado de la NC discrimina IVA sobre su parte del descuento
- **AND** la línea del concepto exento no tiene IVA

### Requirement: Redondeo absorbido por la última línea
Cada línea SHALL redondearse a 2 decimales repartiendo por acumulado: el importe de una línea es el acumulado exacto
del descuento hasta esa línea, redondeado a 2 decimales, menos el acumulado redondeado de la línea anterior. La última
línea de cada factura de origen (mayor `ORDEN`) MUST tomar la diferencia entre el descuento de esa factura y la suma
de las líneas anteriores, de modo que el total de la NC sea igual al descuento otorgado. Ninguna línea de la NC MUST
tener importe negativo, y las líneas que queden en 0 no se insertan.

#### Scenario: Reparto con centavos
- **WHEN** el descuento de una factura no se divide exacto entre sus conceptos
- **THEN** la suma de las líneas de la NC para esa factura es exactamente igual a `SUM(SEMI_PAGOS_MOSTRADOR.DESCUENTO)` de sus cuotas

#### Scenario: Último concepto chico con redondeos hacia arriba
- **WHEN** `PRV_INS_DET_NC_DESC_PRORR` reparte un descuento de 0,17 entre conceptos de la factura de origen de 33, 33, 33 y 1 (en ese orden de `ORDEN`)
- **THEN** la NC tiene en `DET_COMPROBANTES` tres líneas: 0,06, 0,05 y 0,06
- **AND** el concepto de 1 no genera línea (su parte queda en 0)
- **AND** ninguna línea de la NC tiene `TOTAL` negativo y la suma es 0,17

#### Scenario: Reparto sin cambios cuando no hay redondeos acumulados
- **WHEN** se imputa con descuento 125,27 una cuota de la factura F-0001-90003103 (ATAU-4200 por 14.725,00 y SERV-0007 por 16.340,00)
- **THEN** la NC tiene ATAU-4200 por 59,38 y SERV-0007 por 65,89, igual que antes del cambio

### Requirement: Varias facturas de origen en la misma corrida
Cuando las cuotas con descuento de una corrida (`COD_TRANSACCION`) pertenecen a distintas facturas de origen,
SHALL generarse una sola NC, con las líneas de todas esas facturas, cada una con su reparto propio. Las cuotas de
una misma factura MUST sumarse antes de repartir.

#### Scenario: Dos cuotas de facturas distintas
- **WHEN** se imputan con descuento dos cuotas, cada una facturada en un comprobante distinto
- **THEN** se genera una NC cuyas líneas son el reparto del descuento de cada cuota entre los conceptos de su propia factura

#### Scenario: Dos cuotas de la misma factura
- **WHEN** se imputan con descuento dos cuotas de la misma factura de origen
- **THEN** la NC tiene una línea por concepto de esa factura con la suma de ambos descuentos repartida

### Requirement: Factura emitida antes de la NC
`PROC_PROCESAR_PAGOS_YF` SHALL emitir la factura de las cuotas seleccionadas que no tienen factura antes de
generar la NC. Toda cuota con descuento que entra en la NC MUST tener factura de origen: la que ya tenía o la
emitida en la misma corrida.

#### Scenario: Cuota sin factura con "Genera nota de crédito" marcado
- **WHEN** se imputa con descuento una cuota sin factura y `chkGeneraNotaCredito` marcado (`GENERA_NOTA_CRED = 1`)
- **THEN** primero se emite la factura de la cuota por el importe sin descuento
- **AND** después se emite la NC con el descuento repartido entre los conceptos de esa factura

### Requirement: Descuento en la factura o en la NC, nunca en las dos
Según la cuota y `GENERA_NOTA_CRED`, el descuento SHALL quedar en un solo comprobante: en la NC si la cuota ya estaba
facturada o si `GENERA_NOTA_CRED = 1`; dentro de la factura nueva (`DET_COMPROBANTES_DESCUENTOS`) si la cuota no
estaba facturada y `GENERA_NOTA_CRED = 0`.

#### Scenario: Cuota ya facturada
- **WHEN** se imputa con descuento una cuota que ya tiene factura
- **THEN** no se emite factura y la NC lleva el descuento repartido entre los conceptos de la factura existente

#### Scenario: Cuota sin factura, sin "Genera nota de crédito"
- **WHEN** se imputa con descuento una cuota sin factura y `GENERA_NOTA_CRED = 0`
- **THEN** la factura nueva lleva el descuento en `DET_COMPROBANTES_DESCUENTOS`, repartido por concepto como hoy
- **AND** no se emite NC por esa cuota

#### Scenario: Cuota sin factura, con "Genera nota de crédito"
- **WHEN** se imputa con descuento una cuota sin factura y `GENERA_NOTA_CRED = 1`
- **THEN** la factura nueva no tiene filas en `DET_COMPROBANTES_DESCUENTOS` por ese descuento
- **AND** la NC lleva el descuento

### Requirement: Registro del descuento en la cuota
Cuando el descuento va en la NC, la cuota SHALL quedar con un pago nuevo vinculado a la NC que lleva el
descuento (`PROC_PROCESAR_PAGOS_YF_NCCUOTA`), y el pago imputado MUST quedar con `DESCUENTO = 0`, tanto si la
factura ya existía como si se emitió en la corrida.

#### Scenario: Cuota facturada en la misma corrida con NC
- **WHEN** se imputa con descuento una cuota sin factura y `GENERA_NOTA_CRED = 1`
- **THEN** el pago imputado de la cuota queda con la factura nueva y `DESCUENTO = 0`
- **AND** existe un pago nuevo de la cuota con la NC en `COD_TALONARIO_FACTURACION`/`NRO_COMPROBANTE_FACTURACION` y el descuento en `DESCUENTO`

### Requirement: Sucursal de la NC
La NC SHALL quedar con la sucursal (`COMPROBANTES.COD_SUCURSAL`) del crédito (`CREDITOS`) cuando la primera cuota
con descuento es de la tabla `CUOTAS`, y con la de la configuración (`CONFIG_CUOTAS_PERIODICAS`) cuando es de
`CUOTAS_PERIODICAS`.

#### Scenario: Cuota de crédito
- **WHEN** la NC se genera por una cuota con `SEMI_PAGOS_MOSTRADOR.TABLA = 'CUOTAS'`
- **THEN** `COMPROBANTES.COD_SUCURSAL` de la NC es el `CREDITOS.COD_SUCURSAL` del crédito de esa cuota

### Requirement: Rama Parques de Chile sin cambios
Con el precompilador `PRJ_PARQUES_DE_CHILE`, la generación de la NC SHALL mantener su comportamiento actual (NC
con IVA y sin IVA con el artículo `COD_ARTICULO_NOTA_CREDITO` del perfil).

#### Scenario: Instalación Parques de Chile
- **WHEN** se imputa con descuento en una base con `PRJ_PARQUES_DE_CHILE`
- **THEN** la NC se arma como antes del cambio, sin reparto por concepto
