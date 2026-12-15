# extension-descuentos-renovacion-masiva Specification

## Purpose

Define qué descuentos fijos de una solicitud (`DESCUENTOS_FIJOS_CUOTAS_PERIOD`) se extienden, y cuánto,
cuando se graba una renovación masiva desde `abm/actualizacionImporteSolicitudesPlanes`, para que los
descuentos porcentuales de 10, 15 y 18 % cubran todo el período renovado.

## Requirements

### Requirement: Extensión de los descuentos porcentuales de 10, 15 y 18 % vigentes
Al grabar una renovación masiva (`btnGrabarRenovacion` -> `PROC_GRABAR_ACTPREMAS_SS` con
`CON_RENOVACION = 1`), sin contrato informado o con `PCOD_CONTRATO_SS` igual al contrato de la
solicitud, con el precompilador `PRJ_PLENITUD` activo, para cada solicitud procesada cuyo contrato
tiene `COD_TIPO_VENCIMIENTO` 1 o 4,
`PROC_GRABAR_ACTPREMAS_SS` SHALL sumar 365 días a `HASTA_FECHA` en cada fila de
`DESCUENTOS_FIJOS_CUOTAS_PERIOD` de la solicitud con `TIPO_DESCUENTO = 'Porcentaje'`, `DESCUENTO` 10,
15 o 18, `DESDE_FECHA` menor o igual a `PFECHA_DESDE` (fecha de actualización del formulario) y
`HASTA_FECHA` mayor o igual al día anterior a `PFECHA_DESDE`: vigente a esa fecha o vencido el día
anterior. No importa cuánto dure el descuento.

#### Scenario: Descuento de 15 % de vigencia corta, vigente a la fecha de actualización
- **WHEN** una solicitud tiene un descuento `Porcentaje` de 15 con `DESDE_FECHA` 01/08/2026 y
  `HASTA_FECHA` 31/12/2026, y se graba la renovación masiva con fecha de actualización 01/12/2026
- **THEN** su `HASTA_FECHA` queda en 31/12/2027 (31/12/2026 + 365)

#### Scenario: Descuento de 18 % que vence el día anterior a la fecha de actualización
- **WHEN** una solicitud tiene un descuento `Porcentaje` de 18 con `DESDE_FECHA` 01/09/2026 y
  `HASTA_FECHA` 31/12/2026, y se graba la renovación masiva con fecha de actualización 01/01/2027
- **THEN** su `HASTA_FECHA` queda en 31/12/2027 (31/12/2026 + 365)

#### Scenario: Descuento de 15 % vencido dos días antes de la fecha de actualización
- **WHEN** una solicitud tiene un descuento `Porcentaje` de 15 con `HASTA_FECHA` 30/12/2026, que dura
  menos de 350 días, y se graba la renovación masiva con fecha de actualización 01/01/2027
- **THEN** su `HASTA_FECHA` no cambia

#### Scenario: Descuento de 10 % de vigencia corta que ya venció
- **WHEN** una solicitud tiene un descuento `Porcentaje` de 10 con `DESDE_FECHA` 01/03/2026 y
  `HASTA_FECHA` 30/06/2026, y se graba la renovación masiva con fecha de actualización 01/12/2026
- **THEN** su `HASTA_FECHA` no cambia

#### Scenario: Descuento de 18 % con fechas incompletas
- **WHEN** un descuento `Porcentaje` de 18 tiene `DESDE_FECHA` o `HASTA_FECHA` nulos
- **THEN** su `HASTA_FECHA` no cambia

#### Scenario: Renovación con el campo Contrato cargado
- **WHEN** se graba la renovación masiva con `PCOD_CONTRATO_SS` igual al contrato de la solicitud, y
  la solicitud tiene un descuento `Porcentaje` de 15 con `DESDE_FECHA` 01/08/2026 y `HASTA_FECHA`
  31/12/2026, con fecha de actualización 01/12/2026
- **THEN** su `HASTA_FECHA` queda en 31/12/2027, igual que sin contrato informado

### Requirement: La regla de extensión vigente se mantiene
En las mismas condiciones de renovación (con o sin contrato informado, según el requisito anterior),
`PROC_GRABAR_ACTPREMAS_SS` SHALL seguir sumando 365 días a
`HASTA_FECHA` en las filas de `DESCUENTOS_FIJOS_CUOTAS_PERIOD` de la solicitud con
`HASTA_FECHA - DESDE_FECHA > 350` y `DESCUENTO <> 100`, de cualquier `TIPO_DESCUENTO`, estén vigentes o
no a `PFECHA_DESDE`. Ninguna otra fila SHALL extenderse.

#### Scenario: Descuento de importe que dura un año
- **WHEN** una solicitud tiene un descuento `Importe` de 19476 con `DESDE_FECHA` 01/01/2026 y
  `HASTA_FECHA` 31/12/2026
- **THEN** su `HASTA_FECHA` queda en 31/12/2027, igual que hoy

#### Scenario: Descuento de importe que dura un año, con el campo Contrato cargado
- **WHEN** se graba la renovación masiva con `PCOD_CONTRATO_SS` igual al contrato de la solicitud, y
  la solicitud tiene un descuento `Importe` con `DESDE_FECHA` 01/01/2026 y `HASTA_FECHA` 31/12/2026
- **THEN** su `HASTA_FECHA` queda en 31/12/2027 (hoy, con el contrato cargado, no se extiende)

#### Scenario: Porcentaje de 50 de vigencia corta
- **WHEN** una solicitud tiene un descuento `Porcentaje` de 50 vigente a `PFECHA_DESDE`, que dura
  menos de 350 días
- **THEN** su `HASTA_FECHA` no cambia

#### Scenario: Descuento de 18 % de un año, ya vencido
- **WHEN** una solicitud tiene un descuento `Porcentaje` de 18 que dura más de 350 días y vence antes
  de `PFECHA_DESDE`
- **THEN** su `HASTA_FECHA` se extiende 365 días, igual que hoy

#### Scenario: Descuento del 100 %
- **WHEN** una solicitud tiene un descuento `Porcentaje` de 100, de cualquier vigencia
- **THEN** su `HASTA_FECHA` no cambia

### Requirement: Cada descuento se extiende una sola vez por renovación
Una fila de `DESCUENTOS_FIJOS_CUOTAS_PERIOD` que cumple las dos reglas anteriores SHALL extenderse 365
días una sola vez en la misma renovación de la solicitud.

#### Scenario: Descuento de 10 % de un año, vigente
- **WHEN** una solicitud tiene un descuento `Porcentaje` de 10 con `DESDE_FECHA` 01/01/2026 y
  `HASTA_FECHA` 31/12/2026, y la fecha de actualización es 01/12/2026
- **THEN** su `HASTA_FECHA` queda en 31/12/2027, no en 31/12/2028

### Requirement: Fuera de la renovación masiva no se extiende ningún descuento
`PROC_GRABAR_ACTPREMAS_SS` SHALL dejar sin cambios `DESCUENTOS_FIJOS_CUOTAS_PERIOD` de una solicitud
cuando `CON_RENOVACION` no es 1, cuando se informa `PCOD_CONTRATO_SS` y la solicitud es de otro
contrato, cuando el contrato no tiene `COD_TIPO_VENCIMIENTO` 1 o 4, o cuando `PRJ_PLENITUD` no está
activo.

#### Scenario: Grabar cambios sin renovación
- **WHEN** se graba desde `btnGrabarCambios` (`CON_RENOVACION = 0`)
- **THEN** ningún `HASTA_FECHA` de `DESCUENTOS_FIJOS_CUOTAS_PERIOD` cambia

#### Scenario: Solicitud de otro contrato
- **WHEN** se graba la renovación con `PCOD_CONTRATO_SS` informado y la sesión incluye una solicitud
  seleccionada de otro contrato
- **THEN** ningún `HASTA_FECHA` de `DESCUENTOS_FIJOS_CUOTAS_PERIOD` de esa solicitud cambia

### Requirement: Con el campo Contrato cargado no se renueva cada solicitud por separado
Cuando se graba la renovación con `PCOD_CONTRATO_SS` informado, `PROC_GRABAR_ACTPREMAS_SS` SHALL NOT
llamar a `PROC_RENOVAR_CONFIG_USU` para las solicitudes, igual que hoy: solo extiende sus descuentos.

#### Scenario: Renovación con contrato cargado no renueva cada solicitud
- **WHEN** se graba la renovación masiva con `PCOD_CONTRATO_SS` informado
- **THEN** `PROC_RENOVAR_CONFIG_USU` no se ejecuta: las solicitudes se renuevan solo a través de la
  renovación del contrato (`PROC_RENOVAR_CONTRATO_SS_USU`), con los mismos mensajes y fechas que hoy
