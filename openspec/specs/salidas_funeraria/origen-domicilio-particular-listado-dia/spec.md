# origen-domicilio-particular-listado-dia Specification

## Purpose

Define cómo se resuelve el campo Origen del listado de salidas del día, distinguiendo el caso en
que la sala del servicio es un domicilio particular del caso de una sala de sepelio real.

## Requirements

### Requirement: Origen resuelto contra la sala de sepelio
`PROC_GET_SALIDAS_FUN_DIA` (branch `TIPO_SALIDA = 'Cierre'`) SHALL devolver en `ORIGEN` el nombre
de la sala de sepelio (`SALAS_SEPELIO.NOMBRE`) asociada al servicio, en vez del nombre de la
sucursal dueña de esa sala.

#### Scenario: Servicio con sala de sepelio distinta de domicilio particular
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` procesa una fila `Cierre` cuya `SALAS_SEPELIO.NOMBRE` no es
  `'DOMICILIO PARTICULAR'`
- **THEN** `ORIGEN` devuelve el `SALAS_SEPELIO.NOMBRE` de esa sala

### Requirement: Origen resuelto contra la localidad cuando la sala es domicilio particular
`PROC_GET_SALIDAS_FUN_DIA` (branch `TIPO_SALIDA = 'Cierre'`) SHALL devolver en `ORIGEN` el nombre de
la localidad (`LOCALIDADES.NOMBRE`) resuelta vía `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP`, cuando
la sala del servicio tiene `SALAS_SEPELIO.NOMBRE = 'DOMICILIO PARTICULAR'`.

#### Scenario: Servicio con sala domicilio particular y localidad cargada
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` procesa una fila `Cierre` cuya `SALAS_SEPELIO.NOMBRE` es
  `'DOMICILIO PARTICULAR'` y `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP` está cargado
- **THEN** `ORIGEN` devuelve el `LOCALIDADES.NOMBRE` de esa localidad
