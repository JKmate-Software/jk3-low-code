## Purpose

Define qué valores manda el modal de `abm/frame_editar_prospecto_crm` al webservice `setProspeccionMovilB_2` al guardar una gestión: sin valores por defecto fijos para Jardín de la Paz y con las fechas en formato de 24 horas.

## ADDED Requirements

### Requirement: Sin valores por defecto fijos para PRJ_PY_JDPAZ
En `FRAME_PROSPECTO_GuardarCliente`, con el precompilador `PRJ_PY_JDPAZ` activo, el sistema SHALL NOT completar en el JS `COD_COMERCIALIZADORA`, `COD_CATEGORIA_MENSAJE` ni `COD_RESULTADO_RECLAMO` cuando `FRAME_PROSPECTO_sPilarProspeccion`, `FRAME_PROSPECTO_sAccion` o `FRAME_PROSPECTO_sResultado` están vacíos: el parámetro SHALL omitirse (`undefined`) y el valor lo resuelve el SP desde la configuración. Con `PRJ_ROVIEDO` activo, los valores por defecto del JS (41, 10 y 2) SHALL mantenerse sin cambios.

#### Scenario: Guardar solo datos del prospecto en Jardín de la Paz
- **WHEN** con `PRJ_PY_JDPAZ` activo se guarda desde el frame, con el bloque de evento (`FORM_EVENTO`) oculto y los combos de pilar, acción y resultado vacíos
- **THEN** la llamada a `setProspeccionMovilB_2` no incluye `COD_COMERCIALIZADORA`, `COD_CATEGORIA_MENSAJE` ni `COD_RESULTADO_RECLAMO`

#### Scenario: Combos completados por el usuario
- **WHEN** con `PRJ_PY_JDPAZ` activo el usuario completa pilar, acción y resultado y guarda
- **THEN** la llamada incluye los valores elegidos en los combos

#### Scenario: Otro cliente con valores por defecto propios
- **WHEN** con `PRJ_ROVIEDO` activo se guarda con los combos vacíos
- **THEN** la llamada incluye `COD_COMERCIALIZADORA` = 41, `COD_CATEGORIA_MENSAJE` = 10 y `COD_RESULTADO_RECLAMO` = 2, igual que antes del cambio

### Requirement: Fechas en formato de 24 horas
`FRAME_PROSPECTO_GuardarCliente` SHALL enviar `FECHA_HORA` y `FECHA_HORA_AGENDA` con formato `YYYY-MM-DD HH:mm:ss` (hora de 00 a 23).

#### Scenario: Gestión cargada por la tarde
- **WHEN** a las 15:30 se guarda una gestión con fecha de agenda 27/11/2026 16:00 (`FRAME_PROSPECTO_dFechaAgenda`)
- **THEN** la llamada envía `FECHA_HORA` con hora 15:30 y `FECHA_HORA_AGENDA` = "2026-11-27 16:00:00", y `PROSPECTACION_MOVIL` queda con esas horas (no 03:30 ni 04:00)

#### Scenario: Gestión cargada por la mañana
- **WHEN** a las 09:15 se guarda una gestión con fecha de agenda 27/11/2026 10:00
- **THEN** la llamada envía `FECHA_HORA` con hora 09:15 y `FECHA_HORA_AGENDA` = "2026-11-27 10:00:00"
