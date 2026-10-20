## MODIFIED Requirements

### Requirement: Listado de salidas del día con instalación como destino
El formulario `abm/salidasFunerariaInstalacion` SHALL mostrar, para el día seleccionado, un listado de salidas funerarias con hora, nombre del extinto, vehículo/empleado y destino (sin columna de origen), donde el campo destino SHALL corresponder a `ENTIDADES.NOMBRE` resuelto vía `SERVICIO_SEPELIO.COD_ENTIDAD_RET_INSTAL` (entidad de retiro de la instalación), salvo que la sala del servicio (`SALAS_SEPELIO.NOMBRE` vía `SERVICIO_SEPELIO.COD_SALA`) sea `'DOMICILIO PARTICULAR'`, en cuyo caso SHALL resolver `LOCALIDADES.NOMBRE` vía `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP` — la misma condición y columna de localidad que usa `PROC_GET_SALIDAS_FUN_DIA` para su columna Origen. Obtenido del stored procedure `PROC_GET_SALIDAS_FUN_DIA_INST`.

#### Scenario: Servicio con cierre e instalación coordinada
- **WHEN** existe un `SERVICIO_SEPELIO` con `FECHA_HORA_SALIDA_SALA` igual a la fecha seleccionada y `COD_ENTIDAD_RET_INSTAL` asignado, y la sala del servicio no es `'DOMICILIO PARTICULAR'`
- **THEN** el listado muestra una fila con hora de salida, extinto, vehículo/empleado y el `NOMBRE` de la entidad referenciada por `COD_ENTIDAD_RET_INSTAL` como destino

#### Scenario: Servicio con sala domicilio particular
- **WHEN** existe un `SERVICIO_SEPELIO` con `FECHA_HORA_SALIDA_SALA` igual a la fecha seleccionada cuya sala (`SALAS_SEPELIO.NOMBRE` vía `COD_SALA`) es `'DOMICILIO PARTICULAR'`
- **THEN** el listado muestra en destino el `NOMBRE` de la localidad referenciada por `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP`, en vez del nombre de la entidad de `COD_ENTIDAD_RET_INSTAL`

#### Scenario: Servicio sin coordinación de instalación
- **WHEN** existe un `SERVICIO_SEPELIO` para la fecha seleccionada sin sala ni entidad de retiro de instalación asignados aún
- **THEN** el listado incluye la fila en la rama "Sin coordinación", igual que hace `PROC_GET_SALIDAS_FUN_DIA` para `abm/salidasFuneraria`, sin destino resuelto
