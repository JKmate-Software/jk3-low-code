# fecha-renovado-historial Specification

## Purpose

Mostrar en la ficha de consulta mostrador de servicios sociales la fecha/hora real de la última
renovación efectivamente ejecutada para una configuración, según el historial de renovaciones,
distinta de la fecha cacheada que ya expone `txtFechaUltimaRenovacion`.

## Requirements

### Requirement: Fecha de renovación más reciente desde el historial
Al cargar los datos de una configuración en la ficha `abm/ConsultaMostradorServiciosSociales`
(función `llenarcamposdet(COD_CONFIGURACION)`), el sistema SHALL mostrar en el control
`txtFechaRenovado` el valor de `FECHA_HORA_REALIZO` de la fila de `CONFIG_CUOTA_PER_RENOVA` con
`COD_CONFIGURACION` igual al de la configuración consultada y el `FECHA_HORA_REALIZO` más alto entre
todas las filas de esa misma `COD_CONFIGURACION`, formateado `DD/MM/YYYY HH:mm`.

#### Scenario: Una sola renovación registrada
- **WHEN** `CONFIG_CUOTA_PER_RENOVA` tiene una única fila para el `COD_CONFIGURACION` consultado
- **THEN** `txtFechaRenovado` muestra el `FECHA_HORA_REALIZO` de esa fila, formateado
  `DD/MM/YYYY HH:mm`

#### Scenario: Varias renovaciones registradas para la misma configuración
- **WHEN** `CONFIG_CUOTA_PER_RENOVA` tiene más de una fila para el `COD_CONFIGURACION` consultado
- **THEN** `txtFechaRenovado` muestra el `FECHA_HORA_REALIZO` de la fila con el `FECHA_HORA_REALIZO`
  más reciente entre todas, no la primera ni la última por `COD_CONFIGURACION`/`FECHA_RENOVACION`

#### Scenario: Sin renovaciones registradas para la configuración
- **WHEN** `CONFIG_CUOTA_PER_RENOVA` no tiene ninguna fila para el `COD_CONFIGURACION` consultado
- **THEN** `txtFechaRenovado` queda vacío, sin error visible para el usuario

#### Scenario: Reset de la ficha
- **WHEN** el usuario limpia/resetea la ficha de consulta (mismo punto donde hoy se limpia
  `txtFechaUltimaRenovacion`)
- **THEN** `txtFechaRenovado` también se vacía

### Requirement: Distinción del control existente
`txtFechaRenovado` SHALL coexistir con `txtFechaUltimaRenovacion` sin reemplazarlo ni alterar su
comportamiento actual: `txtFechaUltimaRenovacion` sigue mostrando el snapshot cacheado en
`CONFIG_CUOTAS_PERIODICAS` (formato `DD/MM/YYYY`), mientras que `txtFechaRenovado` muestra el dato de
auditoría del historial `CONFIG_CUOTA_PER_RENOVA` (formato `DD/MM/YYYY HH:mm`).

#### Scenario: Ambos controles visibles simultáneamente
- **WHEN** se carga una configuración con valores distintos en `CONFIG_CUOTAS_PERIODICAS.FECHA_ULTIMA_RENOVACION`
  y en el `FECHA_HORA_REALIZO` más reciente de `CONFIG_CUOTA_PER_RENOVA`
- **THEN** `txtFechaUltimaRenovacion` y `txtFechaRenovado` muestran cada uno su propio valor, sin que
  uno sobrescriba al otro
