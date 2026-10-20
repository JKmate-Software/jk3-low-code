# redondeo-descuentos-plenitud Specification

## Purpose

Redondear a centenas los montos de descuento que se muestran al presionar "Actualizar" en
`abm/generacion_servicios_sociales`, exclusivamente para clientes bajo el precompilador
`PRJ_PLENITUD`.

## Requirements

### Requirement: Redondeo de montos de descuento visualizados bajo PRJ_PLENITUD
Al hacer click en el botón "Actualizar" (`CONTROL_FORM_111121518`, evento
`CONTROL_FORM_111121518_CLICK`) en `abm/generacion_servicios_sociales`, con el precompilador
`PRJ_PLENITUD` activo, el sistema SHALL mostrar en `txtDescuentosAplicados` el total de
descuentos calculado redondeado con la fórmula `ROUND(:IMPORTE / 100) * 100`, y SHALL mostrar en
`txtTotalConDescuentos` el resultado de restar ese descuento ya redondeado al importe actualizado
(`NUEVO_IMPORTE` devuelto por `JKMT_EVAL_CONFIG`), redondeado a su vez con la misma fórmula.

El redondeo es encadenado, no independiente: `txtTotalConDescuentos` SHALL reflejar
`ROUND((NUEVO_IMPORTE - descuentoYaRedondeado) / 100) * 100`, nunca
`ROUND((NUEVO_IMPORTE - descuentoSinRedondear) / 100) * 100`.

#### Scenario: Actualizar con PRJ_PLENITUD activo redondea ambos montos
- **WHEN** un usuario con `PRJ_PLENITUD` activo hace click en "Actualizar" sobre una
  configuración cuyo `NUEVO_IMPORTE` es 10450 y cuya suma de descuentos (`GRID_CUOTAS`) calcula
  1230
- **THEN** `txtDescuentosAplicados` muestra 1200 (`ROUND(1230 / 100) * 100`)
- **AND** `txtTotalConDescuentos` muestra 9300 (`ROUND((10450 - 1200) / 100) * 100`), calculado a
  partir del descuento ya redondeado, no de 1230

#### Scenario: Actualizar sin PRJ_PLENITUD no redondea
- **WHEN** un usuario sin `PRJ_PLENITUD` activo hace click en "Actualizar" sobre la misma
  configuración (`NUEVO_IMPORTE` 10450, descuentos sumando 1230)
- **THEN** `txtDescuentosAplicados` muestra 1230 sin redondear
- **AND** `txtTotalConDescuentos` muestra 9220 (`10450 - 1230`) sin redondear

### Requirement: El redondeo visual no altera el importe persistido
El redondeo de `txtDescuentosAplicados` y `txtTotalConDescuentos` SHALL ser puramente de
presentación: no SHALL modificar `NUEVO_IMPORTE`, `Label21` (Total), ni ningún valor enviado a un
webservice o persistido en base de datos como resultado de la actualización.

#### Scenario: El importe persistido no se ve afectado por el redondeo visual
- **WHEN** un usuario con `PRJ_PLENITUD` activo hace click en "Actualizar" y luego confirma la
  solicitud (flujo de guardado/generación de certificado)
- **THEN** el importe usado por ese flujo posterior es el mismo `NUEVO_IMPORTE` sin redondear que
  ya se usaba antes de este cambio, no el valor redondeado mostrado en pantalla
