## Purpose

Muestra, para un día seleccionado, las salidas funerarias del formulario `abm/salidasFunerariaInstalacion` con la instalación (entidad de retiro) como destino en pantalla, en lugar del destino final que usa `abm/salidasFuneraria`.

## Requirements

### Requirement: Listado de salidas del día con instalación como destino
El formulario `abm/salidasFunerariaInstalacion` SHALL mostrar, para el día seleccionado, un listado de instalaciones funerarias con hora, nombre del extinto, vehículo/empleado, destino (sin columna de origen), nombre de la cobertura del servicio y nombre del tipo de servicio, donde:
- El día seleccionado y la hora mostrada de la rama coordinada SHALL basarse en `SERVICIO_SEPELIO.FECHA_HORA_RETIRO_INSTAL` (no en `FECHA_HORA_SALIDA_SALA`, que corresponde a la salida de sala de destino final).
- El campo `TIPO_SALIDA` de esa rama coordinada SHALL ser `'Instalación'` (no `'Cierre'`).
- El vehículo/empleado de esa rama SHALL resolverse considerando únicamente operadores de `SERVICIOS_SEPELIOS_OPERADORES` con `OPERACION = 'Traslado Instalación'` (no `'Traslado Destino Final'`).
- El nombre del empleado dentro de la columna vehículo/empleado SHALL construirse tomando únicamente la primera palabra de `EMPLEADOS.APELLIDO` seguida de la primera palabra de `EMPLEADOS.NOMBRE` (ej. apellido "DELGADO GONZALEZ" y nombre "CRISTHIAN NICOLAS" se muestran como "DELGADO CRISTHIAN"), en lugar del campo completo `EMPLEADOS.APELLIDO_NOMBRE`. Si el operador no tiene empleado asociado, SHALL mostrarse `'Sin empleado'`.
- Por cada operador incluido, la columna vehículo/empleado SHALL agregar además la función del empleado (`FUNCIONES_OPERACIONES_SERV_SEP.DESCRIPCION` vía `SERVICIOS_SEPELIOS_OPERADORES.COD_FUNCION_OPERACION_SERV_SEP`) junto al vehículo y el empleado. Si el operador no tiene función cargada (`COD_FUNCION_OPERACION_SERV_SEP` NULL), SHALL omitirse la función para ese operador sin afectar el resto de la fila ni del listado.
- El campo destino SHALL corresponder a `ENTIDADES.NOMBRE` resuelto vía `SERVICIO_SEPELIO.COD_ENTIDAD_RET_INSTAL` (entidad de retiro de la instalación), salvo que la sala del servicio (`SALAS_SEPELIO.NOMBRE` vía `SERVICIO_SEPELIO.COD_SALA`) sea `'DOMICILIO PARTICULAR'`, en cuyo caso SHALL resolver `LOCALIDADES.NOMBRE` vía `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP` — la misma condición y columna de localidad que usa `PROC_GET_SALIDAS_FUN_DIA` para su columna Origen.
- El campo `NOMBRE_COBERTURA` SHALL resolverse como el `COBERTURA.DESCRIPCION` del primer registro no anulado de `SERVICIO_SEPELIO_ARTICULOS` del servicio que tenga `COD_COBERTURA` asignado, o quedar vacío si el servicio no tiene ningún artículo con cobertura asignada.
- El campo `NOMBRE_TIPO_SERVICIO` SHALL resolverse como `TIPO_SERVICIO.DESCRIPCION` vía `SERVICIO_SEPELIO.COD_TIPO_SERVICIO`, o quedar vacío si el servicio no tiene tipo de servicio asignado.
- Ambos campos nuevos SHALL resolverse igual en las dos ramas del listado (Instalación y Sin coordinación).
- Un `SERVICIO_SEPELIO` con `COD_TIPO_SERVICIO` igual a 25 o 31 SHALL excluirse del listado por completo, en ambas ramas (Instalación y Sin coordinación).

Obtenido del stored procedure `PROC_GET_SALIDAS_FUN_DIA_INST`.

#### Scenario: Servicio con cierre e instalación coordinada
- **WHEN** existe un `SERVICIO_SEPELIO` con `FECHA_HORA_RETIRO_INSTAL` igual a la fecha seleccionada y `COD_ENTIDAD_RET_INSTAL` asignado, y la sala del servicio no es `'DOMICILIO PARTICULAR'`
- **THEN** el listado muestra una fila con `TIPO_SALIDA = 'Instalación'`, hora de `FECHA_HORA_RETIRO_INSTAL`, extinto, vehículo/empleado con operadores `OPERACION = 'Traslado Instalación'`, y el `NOMBRE` de la entidad referenciada por `COD_ENTIDAD_RET_INSTAL` como destino

#### Scenario: Servicio con sala domicilio particular
- **WHEN** existe un `SERVICIO_SEPELIO` con `FECHA_HORA_RETIRO_INSTAL` igual a la fecha seleccionada cuya sala (`SALAS_SEPELIO.NOMBRE` vía `COD_SALA`) es `'DOMICILIO PARTICULAR'`
- **THEN** el listado muestra en destino el `NOMBRE` de la localidad referenciada por `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP`, en vez del nombre de la entidad de `COD_ENTIDAD_RET_INSTAL`

#### Scenario: Servicio sin coordinación de instalación
- **WHEN** existe un `SERVICIO_SEPELIO` para la fecha seleccionada sin sala ni entidad de retiro de instalación asignados aún
- **THEN** el listado incluye la fila en la rama "Sin coordinación", igual que hace `PROC_GET_SALIDAS_FUN_DIA` para `abm/salidasFuneraria`, sin destino resuelto

#### Scenario: Servicio con cobertura y tipo de servicio asignados
- **WHEN** existe un `SERVICIO_SEPELIO` con un registro no anulado en `SERVICIO_SEPELIO_ARTICULOS` que tiene `COD_COBERTURA` asignado, y con `COD_TIPO_SERVICIO` asignado
- **THEN** la fila del listado muestra el `DESCRIPCION` de esa `COBERTURA` en `NOMBRE_COBERTURA` y el `DESCRIPCION` del `TIPO_SERVICIO` referenciado en `NOMBRE_TIPO_SERVICIO`

#### Scenario: Servicio sin cobertura ni tipo de servicio asignados
- **WHEN** existe un `SERVICIO_SEPELIO` sin ningún artículo con `COD_COBERTURA` asignado y sin `COD_TIPO_SERVICIO` asignado
- **THEN** la fila del listado muestra `NOMBRE_COBERTURA` y `NOMBRE_TIPO_SERVICIO` vacíos, sin romper el resto de las columnas de esa fila

#### Scenario: Operador con función cargada
- **WHEN** un operador de `SERVICIOS_SEPELIOS_OPERADORES` incluido en la fila (`OPERACION = 'Traslado Instalación'`) tiene `COD_FUNCION_OPERACION_SERV_SEP` asignado
- **THEN** la columna vehículo/empleado de ese operador muestra también el `DESCRIPCION` de `FUNCIONES_OPERACIONES_SERV_SEP` junto al vehículo y el empleado

#### Scenario: Operador sin función cargada
- **WHEN** un operador de `SERVICIOS_SEPELIOS_OPERADORES` incluido en la fila tiene `COD_FUNCION_OPERACION_SERV_SEP` NULL
- **THEN** la columna vehículo/empleado de ese operador muestra solo vehículo y empleado, sin función, y el `LIST()` del procedure no falla por ese operador

#### Scenario: Servicio con tipo de servicio excluido (Instalación)
- **WHEN** existe un `SERVICIO_SEPELIO` con `FECHA_HORA_RETIRO_INSTAL` igual a la fecha seleccionada y `COD_TIPO_SERVICIO` igual a 25 o 31
- **THEN** el listado no incluye ninguna fila para ese servicio

#### Scenario: Servicio con tipo de servicio excluido (Sin coordinación)
- **WHEN** existe un `SERVICIO_SEPELIO` sin sala ni entidad de retiro de instalación asignados, con `FECHA` igual o posterior a hoy, y `COD_TIPO_SERVICIO` igual a 25 o 31
- **THEN** el listado no incluye ninguna fila para ese servicio en la rama "Sin coordinación"

#### Scenario: Empleado con apellido y nombre compuestos
- **WHEN** un operador incluido en la fila tiene un empleado con `APELLIDO = 'DELGADO GONZALEZ'` y `NOMBRE = 'CRISTHIAN NICOLAS'`
- **THEN** la columna vehículo/empleado muestra el nombre del empleado como "DELGADO CRISTHIAN"

#### Scenario: Empleado con apellido y nombre de una sola palabra
- **WHEN** un operador incluido en la fila tiene un empleado con `APELLIDO` y `NOMBRE` de una sola palabra cada uno
- **THEN** la columna vehículo/empleado muestra el nombre del empleado igual que antes, sin truncar nada

#### Scenario: Operador sin empleado asociado
- **WHEN** un operador incluido en la fila no tiene empleado asociado
- **THEN** la columna vehículo/empleado muestra `'Sin empleado'` en lugar de un nombre

### Requirement: TIPO_SALIDA sin padding de espacios
`PROC_GET_SALIDAS_FUN_DIA_INST` SHALL devolver `TIPO_SALIDA` sin espacios de relleno (padding) al
final del valor, en ninguna de las dos ramas del `UNION ALL` -- el valor recibido por el cliente
SHALL ser exactamente `Instalación` o exactamente `Sin coordinación`, sin caracteres extra, para que
una comparación estricta de string (`=== "Instalación"`) en el consumidor coincida.

#### Scenario: Rama de instalación coordinada
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA_INST` procesa un servicio con instalación coordinada (branch
  `Instalación`)
- **THEN** el `TIPO_SALIDA` devuelto es exactamente `Instalación` (11 caracteres), sin espacios de
  relleno

#### Scenario: Rama de servicios sin coordinación
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA_INST` procesa un servicio de la categoría `Sin coordinación`
- **THEN** el `TIPO_SALIDA` devuelto es exactamente `Sin coordinación` (16 caracteres), sin espacios
  de relleno adicionales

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

### Requirement: Navegación, reloj y refresco iguales a salidasFuneraria
El formulario `abm/salidasFunerariaInstalacion` SHALL replicar el comportamiento de navegación de día, reloj en vivo, refresco automático cada 1 minuto y resaltado de la fila "próxima a salir" del formulario `abm/salidasFuneraria`, sin alterar la lógica de ese formulario existente.

#### Scenario: Cambio de día con flechas de navegación
- **WHEN** el usuario usa las flechas de navegación de día en `abm/salidasFunerariaInstalacion`
- **THEN** el listado se actualiza para mostrar las salidas del nuevo día seleccionado, igual que en `abm/salidasFuneraria`

#### Scenario: Refresco automático
- **WHEN** transcurre 1 minuto sin interacción del usuario
- **THEN** el evento `FORM_SCRIPTS` vuelve a invocar el webservice del listado y repinta las filas con los datos actualizados
