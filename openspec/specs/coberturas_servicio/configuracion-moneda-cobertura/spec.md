# configuracion-moneda-cobertura Specification

## Purpose

Permite configurar en qué moneda está expresado el monto que una cobertura cubre por artículo
(`COBERTURAS_ARTICULOS_FACTURAR`), para que el alta de esa cobertura en un servicio de sepelio o una
llamada pueda pesificarlo correctamente en vez de asumir siempre moneda local.

## Requirements

### Requirement: Selección de moneda al configurar una cobertura
`abm/coberturas_servicio` SHALL exponer un control de selección de moneda para `COBERTURA.COD_MONEDA`
(FK a `MONEDAS`), editable al crear o modificar una cobertura. Dejar la selección vacía SHALL guardar
`COD_MONEDA = NULL`, equivalente a moneda corriente del sistema (sin pesificación al usar esa
cobertura). Todos los artículos configurados en `COBERTURAS_ARTICULOS_FACTURAR` para una misma
cobertura comparten esa única moneda — el formulario no permite ni necesita una moneda distinta por
artículo dentro de la misma cobertura.

#### Scenario: Configurar una cobertura con moneda extranjera
- **WHEN** el usuario crea o edita una cobertura y selecciona una moneda distinta de la local en el
  nuevo control
- **THEN** `COBERTURA.COD_MONEDA` queda guardado con esa moneda

#### Scenario: Configurar una cobertura sin seleccionar moneda
- **WHEN** el usuario crea o edita una cobertura sin tocar el control de moneda
- **THEN** `COBERTURA.COD_MONEDA` queda `NULL`, sin ningún cambio de comportamiento respecto a las
  coberturas existentes antes de este change
