# Spec Delta

## MODIFIED Requirements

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
