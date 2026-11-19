## MODIFIED Requirements

### Requirement: Columnas del listado
Cada fila de `gridEncuestasConfServ` SHALL mostrar: el código de servicio
(`SERVICIO_SEPELIO.CODIGO`), el nombre del fallecido (`EXTINTOS.APELLIDO_NOMBRE` del extinto
asociado al servicio), la fecha de cierre (`SERVICIO_SEPELIO.FECHA_HORA_FIN_SERV`), la Sala y
Localidad donde se prestó el servicio, y los datos de contacto del cliente del servicio.

La columna "Sala" SHALL mostrar el nombre de la sala (`SALAS_SEPELIO.NOMBRE`, vía
`SERVICIO_SEPELIO.COD_SALA`) y, debajo en una segunda línea en texto atenuado, el nombre de la
localidad de esa sala (`LOCALIDADES.NOMBRE`, vía `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP`). La
segunda línea SHALL omitirse cuando el servicio no tiene localidad de sala cargada.

La columna "Cliente del Servicio" SHALL mostrar el nombre del cliente (`CLIENTES.NOMBRE`, vía
`SERVICIO_SEPELIO.COD_CLIENTE`) y, debajo en texto atenuado, su teléfono fijo (`CLIENTES.TELEFONO`,
con etiqueta "Tel:") y su teléfono celular (`CLIENTES.TELEFONO_MOVIL`, con etiqueta "Cel:"), cada
uno en su propia línea. Cada línea de teléfono SHALL omitirse cuando el campo correspondiente no
tiene valor cargado.

#### Scenario: Servicio con extinto asociado
- **WHEN** el servicio listado tiene un registro en `SERVICIOS_SEPELIOS_EXTINTOS` con su
  `EXTINTOS.APELLIDO_NOMBRE`
- **THEN** la columna "Fallecido" muestra ese nombre

#### Scenario: Servicio con sala y localidad cargadas
- **WHEN** el servicio listado tiene `COD_SALA` y `COD_LOCALIDAD_SALA_SEP` cargados
- **THEN** la columna "Sala" muestra el nombre de la sala en la primera línea y el nombre de la
  localidad, en texto atenuado, en la segunda línea

#### Scenario: Servicio con sala pero sin localidad
- **WHEN** el servicio listado tiene `COD_SALA` cargado pero `COD_LOCALIDAD_SALA_SEP` vacío
- **THEN** la columna "Sala" muestra únicamente el nombre de la sala, sin segunda línea

#### Scenario: Servicio con cliente y teléfono cargados
- **WHEN** el servicio listado tiene `COD_CLIENTE` cargado y el cliente tiene `TELEFONO` cargado
- **THEN** la columna "Cliente del Servicio" muestra el nombre del cliente en la primera línea y,
  en texto atenuado, "Tel: " seguido del teléfono en la segunda línea

#### Scenario: Servicio con cliente sin teléfono cargado
- **WHEN** el servicio listado tiene `COD_CLIENTE` cargado y el cliente no tiene `TELEFONO` ni
  `TELEFONO_MOVIL` cargados
- **THEN** la columna "Cliente del Servicio" muestra únicamente el nombre del cliente, sin
  líneas de teléfono

#### Scenario: Servicio con cliente con celular pero sin teléfono fijo
- **WHEN** el servicio listado tiene `COD_CLIENTE` cargado y el cliente tiene `TELEFONO_MOVIL`
  cargado pero `TELEFONO` vacío
- **THEN** la columna "Cliente del Servicio" muestra el nombre del cliente y, debajo, "Cel: "
  seguido del celular - sin omitir el dato por tener el fijo vacío
