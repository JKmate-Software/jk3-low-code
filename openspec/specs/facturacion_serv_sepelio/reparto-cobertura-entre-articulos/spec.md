# reparto-cobertura-entre-articulos Specification

## Purpose

Define cómo se reparte, al facturar una cobertura de entidad desde `abm/facturacion_serv_sepelio`, el
monto cubierto entre los artículos configurados para esa cobertura en `COBERTURAS_ARTICULOS_FACTURAR`,
para que el detalle por artículo sea proporcional y siempre se calcule en una sola moneda.

## Requirements

### Requirement: Peso del reparto en moneda local
Cuando la cobertura factura por detalle de cobertura (`CASO` `1W`), `LIST_COBERTURA_ART_A_FACTURAR`
SHALL repartir `SEPENT_MONTO_CUBRE` entre los artículos de `COBERTURAS_ARTICULOS_FACTURAR` en
proporción a un peso en moneda local: `(CF.MONTO * cotización) - CF.DESCUENTO`. Ese peso SHALL usarse
tanto en `SUMA_DETALLE` como en el `MONTO_DETALLE` de cada artículo.

#### Scenario: Cobertura en moneda extranjera con varios artículos y descuento
- **WHEN** se lista para facturar (`PROC_CREAR_FACT_DE_COBERTURA` o `PROC_VALIDAR_FACT_DE_COBERTURA`)
  una cobertura con `COBERTURA.COD_MONEDA` distinto de `MONEDA_COR`, con dos o más filas en
  `COBERTURAS_ARTICULOS_FACTURAR` y `DESCUENTO` distinto de 0 en al menos una
- **THEN** `MONTO_DETALLE` de cada artículo es `(CF.MONTO * cotización vigente de
  COBERTURA.COD_MONEDA) - CF.DESCUENTO`, `SUMA_DETALLE` es la suma de esos pesos, y `TOTAL_ARTICULO`
  es `MONTO_DETALLE / SUMA_DETALLE * SEPENT_MONTO_CUBRE`

#### Scenario: El total repartido sigue igual al monto cubierto
- **WHEN** se reparte una cobertura en moneda extranjera entre varios artículos
- **THEN** la suma de `TOTAL_ARTICULO` coincide con `SERVICIO_SEPELIO_ENTIDADES.MONTO_CUBRE -
  DESCUENTO`, dentro de la tolerancia de 0.009 que valida `PROC_VALIDAR_FACT_DE_COBERTURA`

### Requirement: Cotización usada para el peso
Si `COBERTURA.COD_MONEDA` no es `NULL` y es distinto de `MONEDA_COR`, la cotización del peso SHALL ser
la vigente a la fecha actual según `DATOS_MONEDA(COBERTURA.COD_MONEDA, CURRENT_DATE)`, o 1 si no hay
cotización cargada. Si `COBERTURA.COD_MONEDA` es `NULL` o igual a `MONEDA_COR`, SHALL ser 1. El peso
no depende de `SERVICIO_SEPELIO_ENTIDADES.COD_MONEDA`/`COTIZACION`.

#### Scenario: Cobertura en moneda extranjera sin cotización guardada en el servicio
- **WHEN** se lista para facturar una cobertura con `COBERTURA.COD_MONEDA` distinto de `MONEDA_COR`
  cuya fila en `SERVICIO_SEPELIO_ENTIDADES` tiene `COD_MONEDA`/`COTIZACION` en `NULL` (por ejemplo, un
  servicio convertido desde una llamada)
- **THEN** el peso de cada artículo usa la cotización de `DATOS_MONEDA(COBERTURA.COD_MONEDA,
  CURRENT_DATE)`, no 1

#### Scenario: Cobertura sin moneda configurada (control negativo)
- **WHEN** se lista para facturar una cobertura con `COBERTURA.COD_MONEDA` `NULL` o igual a
  `MONEDA_COR`
- **THEN** `SUMA_DETALLE`, `MONTO_DETALLE` y `TOTAL_ARTICULO` dan los mismos valores que antes de
  este change

### Requirement: Ramas del reparto que no cambian
`LIST_COBERTURA_ART_A_FACTURAR` SHALL mantener sin cambios las ramas de un solo artículo (`CASO`
`1Q`), de detalle por artículos del servicio (`CASO` `2E`) y de agregados de entidad (`CASO` `3`), y
también su firma y sus campos de salida.

#### Scenario: Cobertura con un solo artículo a facturar
- **WHEN** se lista para facturar una cobertura con una sola fila en `COBERTURAS_ARTICULOS_FACTURAR`
- **THEN** `TOTAL_ARTICULO` es `SEPENT_MONTO_CUBRE`, igual que antes de este change, tenga o no
  moneda configurada

#### Scenario: Cobertura que factura por artículos del servicio
- **WHEN** se lista para facturar una cobertura con `COBERTURA.FACTURAR_X_DET_SERV_ART_COB = 1`
- **THEN** el reparto sobre `SERVICIO_SEPELIO_ARTICULOS.TOTAL` no cambia respecto de antes de este
  change
