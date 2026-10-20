## Purpose

Muestra, para un día seleccionado, las salidas funerarias del formulario `abm/salidasFunerariaInstalacion` con la instalación (entidad de retiro) como destino en pantalla, en lugar del destino final que usa `abm/salidasFuneraria`.

## ADDED Requirements

### Requirement: Listado de salidas del día con instalación como destino
El formulario `abm/salidasFunerariaInstalacion` SHALL mostrar, para el día seleccionado, un listado de salidas funerarias con hora, nombre del extinto, vehículo/empleado, origen y destino, donde el campo destino SHALL corresponder a `ENTIDADES.NOMBRE` resuelto vía `SERVICIO_SEPELIO.COD_ENTIDAD_RET_INSTAL` (entidad de retiro de la instalación), obtenido del stored procedure `PROC_GET_SALIDAS_FUN_DIA_INST`.

#### Scenario: Servicio con cierre e instalación coordinada
- **WHEN** existe un `SERVICIO_SEPELIO` con `FECHA_HORA_SALIDA_SALA` igual a la fecha seleccionada y `COD_ENTIDAD_RET_INSTAL` asignado
- **THEN** el listado muestra una fila con hora de salida, extinto, vehículo/empleado, origen y el `NOMBRE` de la entidad referenciada por `COD_ENTIDAD_RET_INSTAL` como destino

#### Scenario: Servicio sin coordinación de instalación
- **WHEN** existe un `SERVICIO_SEPELIO` para la fecha seleccionada sin sala ni entidad de retiro de instalación asignados aún
- **THEN** el listado incluye la fila en la rama "Sin coordinación", igual que hace `PROC_GET_SALIDAS_FUN_DIA` para `abm/salidasFuneraria`, sin destino resuelto

### Requirement: Navegación, reloj y refresco iguales a salidasFuneraria
El formulario `abm/salidasFunerariaInstalacion` SHALL replicar el comportamiento de navegación de día, reloj en vivo, refresco automático cada 1 minuto y resaltado de la fila "próxima a salir" del formulario `abm/salidasFuneraria`, sin alterar la lógica de ese formulario existente.

#### Scenario: Cambio de día con flechas de navegación
- **WHEN** el usuario usa las flechas de navegación de día en `abm/salidasFunerariaInstalacion`
- **THEN** el listado se actualiza para mostrar las salidas del nuevo día seleccionado, igual que en `abm/salidasFuneraria`

#### Scenario: Refresco automático
- **WHEN** transcurre 1 minuto sin interacción del usuario
- **THEN** el evento `FORM_SCRIPTS` vuelve a invocar el webservice del listado y repinta las filas con los datos actualizados
