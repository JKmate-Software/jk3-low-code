# descuentos-vigentes-fecha-actualizacion Specification

## Purpose

Define qué descuentos de la solicitud cuentan para los totales que muestra "Actualizar" en
`abm/generacion_servicios_sociales`: solo los vigentes a la fecha de actualización, para que lo que
ve el usuario coincida con el descuento que llevan las cuotas.

## Requirements

### Requirement: Totales con descuentos vigentes a la fecha de actualización
Al presionar "Actualizar" (`CONTROL_FORM_111121518`, evento `CONTROL_FORM_111121518_CLICK`), y en
cualquier otro recálculo que use la misma lógica, el sistema SHALL calcular el total de descuentos
sumando solo las filas de `GRID_CUOTAS` cuya vigencia incluye la fecha de `fecha_actualizacion`:
`DESDE_FECHA` ≤ `fecha_actualizacion` ≤ `HASTA_FECHA`, con los extremos incluidos y comparando solo
fechas, sin hora. Una fila sin `DESDE_FECHA` o sin `HASTA_FECHA` SHALL NOT sumar. Cada fila vigente
suma `DESCUENTO` si `TIPO_DESCUENTO` no es `Porcentaje`. Si es `Porcentaje`, suma
`NUEVO_IMPORTE * factor * DESCUENTO / 100`, donde el factor es el de la base de personas de
`base-descuento-solo-personas` (1 sin `PRJ_PLENITUD`); con `DESCUENTO` 100 suma
`NUEVO_IMPORTE * DESCUENTO / 100` sobre el total. `txtDescuentosAplicados` SHALL mostrar ese total
y `txtTotalConDescuentos` SHALL mostrar `NUEVO_IMPORTE` menos ese total, con el redondeo de `redondeo-descuentos-plenitud`
cuando corresponde (`PRJ_PLENITUD` y contrato con `APLICA_REDONDEO = 1`).

#### Scenario: Caso del ticket, descuento de 2026 vencido al 01/01/2027
- **WHEN** con `PRJ_PLENITUD` y redondeo activo, una solicitud solo con personas (factor 1),
  `GRID_CUOTAS` tiene ANTIGUEDAD `Importe` 19476 (01/01/2026–31/12/2026) y ANTIGUEDAD `Porcentaje` 18 (01/01/2027–31/12/2027),
  `fecha_actualizacion` es 01/01/2027, `JKMT_EVAL_CONFIG` devuelve `NUEVO_IMPORTE` 129900 y el
  usuario presiona "Actualizar"
- **THEN** `txtDescuentosAplicados` muestra 23400 (`ROUND(23382 / 100) * 100`)
- **AND** `txtTotalConDescuentos` muestra 106500, y no 42900 y 87000 como antes del cambio

#### Scenario: Fecha dentro del descuento viejo
- **WHEN** con la misma solicitud, `fecha_actualizacion` es 01/12/2026
- **THEN** solo suma el descuento de importe 19476

#### Scenario: Descuentos superpuestos
- **WHEN** dos filas de `GRID_CUOTAS` incluyen la fecha de `fecha_actualizacion`
- **THEN** se suman las dos, igual que antes del cambio

#### Scenario: Extremos del rango
- **WHEN** `fecha_actualizacion` es igual a `DESDE_FECHA` o a `HASTA_FECHA` de una fila
- **THEN** esa fila suma

#### Scenario: Ningún descuento vigente
- **WHEN** ninguna fila de `GRID_CUOTAS` incluye la fecha de `fecha_actualizacion`
- **THEN** `txtDescuentosAplicados` muestra 0 y `txtTotalConDescuentos` muestra `NUEVO_IMPORTE`
  (redondeado si corresponde)

#### Scenario: Descuento recién cargado en la grilla
- **WHEN** el usuario agrega un descuento con "Guardar" (todavía sin grabar en la base) y presiona
  "Actualizar"
- **THEN** la fila cuenta según su vigencia, como las filas que vinieron de la base

#### Scenario: Otro cliente
- **WHEN** sin `PRJ_PLENITUD`, con los descuentos del caso del ticket, `fecha_actualizacion`
  01/01/2027 y `NUEVO_IMPORTE` 129900
- **THEN** `txtDescuentosAplicados` muestra 23382 y `txtTotalConDescuentos` 106518, sin redondear
