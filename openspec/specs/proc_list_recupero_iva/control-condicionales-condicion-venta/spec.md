# proc_list_recupero_iva/control-condicionales-condicion-venta Specification

## Purpose

Permite detectar, antes de que el reporte de recupero de IVA (`PROC_LIST_RECUPERO_IVA`) muestre
`CONDICION_VENTA` vacía, las condiciones de venta sin condicional contable de plazo (1/2/3) y las
facturas de contratos a las que les falta ese condicional.

## Requirements

### Requirement: Condiciones de venta sin configurar
La consulta de control `docs/auditorias/control-condiciones-venta-sin-condicional.md` SHALL devolver una
fila con `TIPO = 'CONDICION_SIN_CONFIGURAR'` por cada condición de venta (`CONDICIONES_VENTAS`) usada en
algún contrato (`CONTRATOS.COD_CONDICION_VENTA`) con `FECHA` desde la fecha de corte de la consulta, que
no tenga ninguna fila en `COND_VENTAS_CONDICIONALES` con `COD_CONDICIONAL` 1, 2 o 3. Cada fila incluye
`COD_CONDICION_VENTA`, `DESCRIPCION`, `CANT_PERIODOS_EN_MESES`, `CONTRATOS` (cantidad de contratos) y
`FACTURAS` (cantidad de facturas de esos contratos).

#### Scenario: Condición sin mapeo detectada
- **WHEN** la condición 349 "46 Meses 202 Semanas" no tiene fila en `COND_VENTAS_CONDICIONALES` con `COD_CONDICIONAL` 1, 2 o 3 y el contrato 134064 (18/09/2026) la usa
- **THEN** la consulta con fecha de corte 01/01/2026 devuelve una fila `CONDICION_SIN_CONFIGURAR` para 349 con `CONTRATOS = 1` y `FACTURAS = 1`

#### Scenario: Condición configurada no se lista
- **WHEN** todas las condiciones de venta usadas desde la fecha de corte tienen condicional 1, 2 o 3 en `COND_VENTAS_CONDICIONALES`
- **THEN** la consulta no devuelve filas `CONDICION_SIN_CONFIGURAR`

### Requirement: Facturas de contratos sin condicional de plazo
La consulta SHALL devolver una fila con `TIPO = 'FACTURA_SIN_CONDICIONAL'` por cada contrato con `FECHA`
desde la fecha de corte cuya factura (`CONTRATOS.COD_TALONARIO` + `NRO_COMPROBANTE`) tenga una condición
de venta configurada con condicional 1, 2 o 3, pero no tenga ese condicional en
`COMPROBANTES_CONDICIONALES`. Cada fila incluye la condición de venta, el número de contrato
(`PROPUESTA.LEGAJO`), `FECHA_CONTRATO`, `COD_TALONARIO`, `NRO_COMPROBANTE` y `COD_TIPO_PROPUESTA`.

#### Scenario: Factura con condición configurada pero sin condicional
- **WHEN** la factura de un contrato de 2026 tiene condición 68 "CONTADO CTTO" (mapeada al condicional 1) y no tiene condicional 1, 2 ni 3 en `COMPROBANTES_CONDICIONALES`
- **THEN** la consulta devuelve una fila `FACTURA_SIN_CONDICIONAL` con ese contrato y esa factura

#### Scenario: Factura con condicional de plazo no se lista
- **WHEN** la factura de un contrato tiene condicional 1, 2 o 3 en `COMPROBANTES_CONDICIONALES`
- **THEN** la consulta no devuelve fila para ese contrato

### Requirement: Solo lectura
La consulta SHALL ser un único `SELECT`, sin modificar datos ni crear objetos de base, con la fecha de
corte como único valor a editar.

#### Scenario: Ejecución sin efectos
- **WHEN** el desarrollador corre la consulta en tepic-prod
- **THEN** no cambia ninguna fila ni objeto de la base
