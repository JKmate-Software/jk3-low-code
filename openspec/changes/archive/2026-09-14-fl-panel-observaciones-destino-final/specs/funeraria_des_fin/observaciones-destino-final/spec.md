## Purpose

Permite registrar y consultar observaciones libres sobre el destino final de un servicio de
sepelio, en el formulario `100384967-funeraria_des_fin`.

## ADDED Requirements

### Requirement: Registro de observaciones del destino final
El formulario `100384967-funeraria_des_fin` SHALL exponer un control de texto libre (panel
"Observaciones") donde el usuario pueda ingresar observaciones asociadas al destino final del
servicio de sepelio en edición.

#### Scenario: El usuario ingresa una observación y guarda el servicio
- **WHEN** el usuario escribe texto en el control de observaciones del panel "Observaciones" y
  guarda el formulario (botón que invoca `guardarF`)
- **THEN** el webservice `Insertar_Dest_Final` se invoca con el parámetro `OBSERVACIONES_DF` igual
  al texto ingresado, y `SERVICIO_SEPELIO.OBSERVACIONES_DEST_FINAL` queda actualizado con ese valor

#### Scenario: El usuario guarda el servicio sin cargar ninguna observación
- **WHEN** el usuario guarda el formulario sin haber escrito nada en el control de observaciones
- **THEN** el webservice `Insertar_Dest_Final` se invoca con `OBSERVACIONES_DF` vacío o nulo, sin
  provocar error, y el resto de los parámetros de guardado existentes se envían sin cambios

### Requirement: Carga de observaciones ya guardadas
Al abrir un servicio de sepelio que ya tiene una observación de destino final guardada, el
formulario SHALL mostrar ese texto en el control de observaciones.

#### Scenario: El servicio ya tiene una observación guardada
- **WHEN** se carga el formulario para un servicio cuyo `SERVICIO_SEPELIO.OBSERVACIONES_DEST_FINAL`
  tiene texto (el webservice `Get_Ser_Calle_Ser_Sep` devuelve `OBSERVACIONES_DF` no nulo)
- **THEN** el control de observaciones del panel "Observaciones" muestra ese texto tal cual está
  guardado

#### Scenario: El servicio no tiene ninguna observación guardada
- **WHEN** se carga el formulario para un servicio cuyo `Get_Ser_Calle_Ser_Sep` devuelve
  `OBSERVACIONES_DF` nulo
- **THEN** el control de observaciones se muestra vacío
