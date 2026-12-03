# Spec Delta

## Purpose

Define qué cuotas incluye y marca la generación de facturas hijas por recibo, para que las cuotas de
punitorio (facturadas de contado por nota de débito) no queden asociadas a una hija que no las contiene.

## ADDED Requirements

### Requirement: La hija no marca cuotas de punitorio
`PROC_GENERAR_FACTURAS_HIJAS_MOV` SHALL dejar sin `NRO_COMPROBANTE_FACTURA_HIJA` ni
`COD_TALONARIO_FACTURA_HIJA` las cuotas de punitorio del recibo (`MONTO = 0`, `PUNITORIO > 0` y
`DESCUENTO` nulo o 0), y SHALL seguir marcando con la hija generada las demás cuotas del crédito cobradas
en ese recibo.

#### Scenario: Recibo con capital y punitorio del mismo crédito
- **WHEN** un recibo cobra la cuota 5 de un crédito (`MONTO = 500`) y una cuota de punitorio del mismo crédito (`MONTO = 0`, `PUNITORIO = 40`), y se genera la factura hija desde `abm/generar_facturas_hijas`
- **THEN** la hija se genera por 500, la cuota 5 queda con su número y la cuota de punitorio queda con `NRO_COMPROBANTE_FACTURA_HIJA` nulo

#### Scenario: Recibo que solo cobra punitorios de un crédito
- **WHEN** un recibo solo cobra cuotas de punitorio de un crédito y se ejecuta `PROC_GENERAR_FACTURAS_HIJAS_MOV` para ese movimiento
- **THEN** no se genera una factura hija para ese crédito y las cuotas quedan sin hija

#### Scenario: Cuota con descuento y monto cero
- **WHEN** una cuota cobrada tiene `MONTO = 0` y `DESCUENTO > 0`
- **THEN** se sigue tratando como hasta ahora (participa del grupo del crédito y recibe la hija)

### Requirement: Limpieza de cuotas de punitorio ya marcadas
Las cuotas de punitorio (`MONTO = 0`, `PUNITORIO > 0`, `DESCUENTO` nulo o 0) que hoy tienen factura hija
SHALL quedar sin `NRO_COMPROBANTE_FACTURA_HIJA` ni `COD_TALONARIO_FACTURA_HIJA`, en DESARROLLO y en
tepic-prod, con respaldo previo que permita reponer los valores por cuota.

#### Scenario: Conteo después de la limpieza
- **WHEN** se aplica `db-scripts/generar_facturas_hijas/pendientes/02-limpiar-factura-hija-cuotas-punitorio.sql` en tepic-prod (4.899 cuotas medidas el 2026-12-03)
- **THEN** el conteo de cuotas con `MONTO = 0`, `PUNITORIO > 0`, sin descuento y con `NRO_COMPROBANTE_FACTURA_HIJA` informado es 0, y `TMP_HIST_CUOTAS` registra la hija anterior de cada una

#### Scenario: Hijas del capital intactas
- **WHEN** se compara la hija H-0009-00079044 antes y después de la limpieza
- **THEN** su total (2.367,46) y las cuotas de capital que la referencian no cambian; solo la cuota 24 de punitorio del crédito 133576 deja de referenciarla
