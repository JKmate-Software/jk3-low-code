# Spec Delta

## Purpose

Define cómo `PROC_FACT_CONVENIO_CONTRATOS_SS` graba el descuento de cada factura de contratos SS por
convenio cuando el cliente lo muestra por separado, para que cada renglón tribute según su propio
artículo y la factura electrónica cuadre ante la DIAN.

## ADDED Requirements

### Requirement: Un descuento por renglón
Con `DESCUENTO_POR_SEPARADO = 1` (precompilador `PRJ_PLENITUD` o `PRJ_APOGEO`), `PROC_FACT_CONVENIO_CONTRATOS_SS` SHALL grabar en `DET_COMPROBANTES_DESCUENTOS` una fila por cada renglón de `DET_COMPROBANTES` cuyo servicio tenga `DESCUENTO_APLICADO` > 0 en `LIST_DET_TOTAL_CONTRATOS_SS`, con ese importe, `TABLA_DETALLE` 'DET_COMPROBANTES' y `ORDEN_DETALLE` = `ORDEN` del renglón.

#### Scenario: Factura con servicio no gravado y PLENIPET (caso M-0012-00790022)
- **WHEN** se factura un contrato SS cuyas cuotas seleccionadas dan ELITEEXE 1.039.200 (no gravado) y PLENIPET 17.000 (gravado 19%) con 5% de descuento
- **THEN** `DET_COMPROBANTES_DESCUENTOS` tiene dos filas: `ORDEN_DETALLE` 1 con `IMPORTE` 51.960 en `NO_GRAVADO`, y `ORDEN_DETALLE` 2 con `IMPORTE` 850 (`NETO` 714, `IVA_DISCRIMINADO` 136)
- **AND** no hay ninguna fila con `ORDEN_DETALLE` NULL

#### Scenario: Servicio sin descuento
- **WHEN** un servicio de la factura tiene `DESCUENTO_APLICADO` = 0
- **THEN** su renglón no tiene fila en `DET_COMPROBANTES_DESCUENTOS`

### Requirement: El descuento tributa según su renglón
Cada fila de descuento SHALL calcularse con el `COD_ARTICULO` de su propio renglón (`COD_ARTICULO_REFERENCIA` = ese artículo): si es gravado, `NETO` + IVA y una alícuota en `DET_COMPROBANTES_ALICUOTAS` con `TABLA_DETALLE` 'DET_COMPROBANTES_DESCUENTOS' e `IMPORTE` negativo; si es no gravado, todo en `NO_GRAVADO` y sin alícuota.

#### Scenario: Cabecera con el descuento repartido
- **WHEN** termina la factura del caso M-0012-00790022
- **THEN** `COMPROBANTES` queda con `DESCUENTO_NETO` 714, `DESCUENTO_NO_GRAVADO` 51.960, `IVA` 2.578 y `TOTAL` 1.003.390

#### Scenario: El orden de los renglones no cambia el resultado
- **WHEN** PLENIPET es el último renglón, o cuando está entre dos servicios no gravados (como en M-0012-00790034)
- **THEN** solo la fila de descuento de PLENIPET lleva `NETO` e IVA, y la base imponible del IVA es el neto de PLENIPET menos el neto de su descuento

### Requirement: El descuento facturado es el de las cuotas seleccionadas
La suma de `IMPORTE` de las filas de descuento de la factura SHALL ser igual a la suma de `DESCUENTO_APLICADO` de las filas de `SEMI_FILTRO_FACT_CONVENIOS` del contrato con `SELECCION = 1`, redondeada a 2 decimales.

#### Scenario: Cuota no seleccionada
- **WHEN** el contrato tiene en `SEMI_FILTRO_FACT_CONVENIOS` una cuota con descuento y `SELECCION = 0`
- **THEN** ese descuento no se suma a la factura

### Requirement: Clientes sin descuento por separado sin cambios
Con `DESCUENTO_POR_SEPARADO = 0`, `PROC_FACT_CONVENIO_CONTRATOS_SS` SHALL no grabar filas en `DET_COMPROBANTES_DESCUENTOS`, como hasta ahora, y SHALL conservar sus parámetros y columnas de salida.

#### Scenario: Base sin PRJ_PLENITUD ni PRJ_APOGEO
- **WHEN** se presiona `BTN_GENERAR_FACTURA` en `abm/facturacion_contratos_ss_convenios` en una base sin esos precompiladores
- **THEN** la factura se genera igual que antes del cambio y sin descuentos
