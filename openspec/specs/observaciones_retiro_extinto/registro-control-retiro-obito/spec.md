## Purpose

Define el comportamiento para registrar, al retirar un fallecido, el estado del cuerpo (marcado
sobre una silueta), las observaciones del cuerpo y la firma del familiar responsable, a partir de
un servicio de sepelio ya existente.

## Requirements

### Requirement: Autocarga del encabezado del servicio
El sistema SHALL autocompletar el encabezado del formulario (número de servicio, fecha, hora,
fallecido, ciudad, chofer y acompañante) a partir del `COD_SERVICIO_SEPELIO` recibido como
parámetro de entrada, leyendo los datos de `SERVICIO_SEPELIO`, sin que el usuario deba tipear
ningún valor del encabezado.

#### Scenario: Apertura con un servicio válido
- **WHEN** se abre el formulario con un `COD_SERVICIO_SEPELIO` existente
- **THEN** el encabezado muestra número de servicio, fecha, hora, fallecido, ciudad, chofer y
  acompañante correspondientes a ese registro de `SERVICIO_SEPELIO`, en controles de solo lectura

### Requirement: Marcado del cuerpo sobre la silueta
El sistema SHALL permitir dibujar o marcar libremente sobre la imagen de silueta del cuerpo humano,
y persistir el resultado como una imagen asociada al `COD_SERVICIO_SEPELIO` del encabezado.

#### Scenario: Marcar una zona del cuerpo
- **WHEN** el usuario dibuja sobre la silueta (por ejemplo, señala la pierna con una marca)
- **THEN** el trazo queda visible sobre la imagen y, al guardar, se persiste asociado al
  `COD_SERVICIO_SEPELIO` del encabezado

#### Scenario: Reapertura conserva el marcado guardado
- **WHEN** se reabre el formulario con el mismo `COD_SERVICIO_SEPELIO` luego de haber guardado un
  marcado
- **THEN** la imagen del cuerpo se muestra con el marcado guardado previamente, sin que el usuario
  tenga que volver a dibujarlo

### Requirement: Observaciones del cuerpo
El sistema SHALL persistir el texto de observaciones del cuerpo en
`SERVICIO_SEPELIO.OBSERV_CUERPO_RETIRO` para el `COD_SERVICIO_SEPELIO` del encabezado - columna
propia de este control, distinta de `SERVICIO_SEPELIO.OBSERV_RETIRA` (que pertenece al circuito de
logística de retiro/despacho y no debe modificarse desde acá).

#### Scenario: Guardar observaciones
- **WHEN** el usuario escribe una observación sobre el cuerpo y confirma el guardado
- **THEN** `SERVICIO_SEPELIO.OBSERV_CUERPO_RETIRO` para ese `COD_SERVICIO_SEPELIO` queda con el
  texto ingresado, y `SERVICIO_SEPELIO.OBSERV_RETIRA` no se modifica

### Requirement: Firma y aclaración del familiar responsable
El sistema SHALL permitir capturar la firma a mano alzada y la aclaración (nombre) del familiar
responsable, y persistir ambos datos asociados al `COD_SERVICIO_SEPELIO` del encabezado.

#### Scenario: Firmar y guardar
- **WHEN** el familiar responsable dibuja su firma, el usuario ingresa la aclaración, y confirma el
  guardado
- **THEN** la firma y la aclaración quedan guardadas asociadas al `COD_SERVICIO_SEPELIO` del
  encabezado

### Requirement: Título del panel de datos del servicio
El panel que agrupa los datos autocargados del servicio (`PANEL_ENCABEZADO`,
`COD_PROCESO_SISTEMA_CONTROL` 11258290) SHALL mostrarse con el título "Datos del servicio".

#### Scenario: Apertura del formulario
- **WHEN** se abre `observacionesRetiroExtinto`
- **THEN** el primer panel (`PANEL_ENCABEZADO`) muestra el título "Datos del servicio" y ya no
  "Encabezado"
