## MODIFIED Requirements

### Requirement: Listado de salidas del día con instalación como destino
El formulario `abm/salidasFunerariaInstalacion` SHALL mostrar, para el día seleccionado, un listado de instalaciones funerarias con hora, nombre del extinto, vehículo/empleado y destino (sin columna de origen), donde:
- El día seleccionado y la hora mostrada de la rama coordinada SHALL basarse en `SERVICIO_SEPELIO.FECHA_HORA_RETIRO_INSTAL` (no en `FECHA_HORA_SALIDA_SALA`, que corresponde a la salida de sala de destino final).
- El campo `TIPO_SALIDA` de esa rama coordinada SHALL ser `'Instalación'` (no `'Cierre'`).
- El vehículo/empleado de esa rama SHALL resolverse considerando únicamente operadores de `SERVICIOS_SEPELIOS_OPERADORES` con `OPERACION = 'Traslado Instalacion'` (no `'Traslado Destino Final'`).
- El campo destino SHALL corresponder a `ENTIDADES.NOMBRE` resuelto vía `SERVICIO_SEPELIO.COD_ENTIDAD_RET_INSTAL` (entidad de retiro de la instalación), salvo que la sala del servicio (`SALAS_SEPELIO.NOMBRE` vía `SERVICIO_SEPELIO.COD_SALA`) sea `'DOMICILIO PARTICULAR'`, en cuyo caso SHALL resolver `LOCALIDADES.NOMBRE` vía `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP` — la misma condición y columna de localidad que usa `PROC_GET_SALIDAS_FUN_DIA` para su columna Origen.

Obtenido del stored procedure `PROC_GET_SALIDAS_FUN_DIA_INST`.

#### Scenario: Servicio con cierre e instalación coordinada
- **WHEN** existe un `SERVICIO_SEPELIO` con `FECHA_HORA_RETIRO_INSTAL` igual a la fecha seleccionada y `COD_ENTIDAD_RET_INSTAL` asignado, y la sala del servicio no es `'DOMICILIO PARTICULAR'`
- **THEN** el listado muestra una fila con `TIPO_SALIDA = 'Instalación'`, hora de `FECHA_HORA_RETIRO_INSTAL`, extinto, vehículo/empleado con operadores `OPERACION = 'Traslado Instalacion'`, y el `NOMBRE` de la entidad referenciada por `COD_ENTIDAD_RET_INSTAL` como destino

#### Scenario: Servicio con sala domicilio particular
- **WHEN** existe un `SERVICIO_SEPELIO` con `FECHA_HORA_RETIRO_INSTAL` igual a la fecha seleccionada cuya sala (`SALAS_SEPELIO.NOMBRE` vía `COD_SALA`) es `'DOMICILIO PARTICULAR'`
- **THEN** el listado muestra en destino el `NOMBRE` de la localidad referenciada por `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP`, en vez del nombre de la entidad de `COD_ENTIDAD_RET_INSTAL`

#### Scenario: Servicio sin coordinación de instalación
- **WHEN** existe un `SERVICIO_SEPELIO` para la fecha seleccionada sin sala ni entidad de retiro de instalación asignados aún
- **THEN** el listado incluye la fila en la rama "Sin coordinación", igual que hace `PROC_GET_SALIDAS_FUN_DIA` para `abm/salidasFuneraria`, sin destino resuelto

## ADDED Requirements

### Requirement: Rotulado de pantalla como instalaciones
El evento `FORM_SCRIPTS` de `abm/salidasFunerariaInstalacion` SHALL rotular el título, el placeholder de listado vacío y el contador de filas con la palabra "instalación/instalaciones", no "salida(s)", dado que la pantalla es específicamente de instalaciones.

#### Scenario: Título del día
- **WHEN** se pinta la fecha navegada (elemento `#sfTitulo`)
- **THEN** el texto es "Instalaciones de hoy" si la fecha navegada es hoy, o "Instalaciones del día" en caso contrario

#### Scenario: Listado vacío
- **WHEN** no hay filas para la fecha navegada
- **THEN** el placeholder de listado vacío muestra "Sin instalaciones programadas para hoy" (si es hoy) o "Sin instalaciones programadas para este día" (en caso contrario)

#### Scenario: Contador de filas
- **WHEN** se pintan las filas del listado (elemento `#sfConteo`)
- **THEN** el contador muestra "0 instalaciones programadas" si no hay filas, "1 instalación programada" si hay una sola, o "N instalaciones programadas" si hay más de una
