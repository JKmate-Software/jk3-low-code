## Purpose

Define el comportamiento para registrar, al momento del retiro, los accesorios y la vestimenta que
el fallecido lleva puestos, reemplazando el campo de texto libre del control en papel por un
registro estructurado por artículo sobre `SERVICIOS_SEPELIOS_INDUMENTA`.

## ADDED Requirements

### Requirement: Alta de indumentaria recibida
El sistema SHALL permitir agregar filas a `SERVICIOS_SEPELIOS_INDUMENTA` (`COD_SERVICIO_SEPELIO`,
`COD_INDUMENTARIA`, `CANT_RECIBIDA`, `OBSERVACIONES`) para el servicio del encabezado, eligiendo el
artículo desde el catálogo `INDUMENTARIAS`.

#### Scenario: Agregar un accesorio recibido
- **WHEN** el usuario elige un artículo del catálogo `INDUMENTARIAS`, indica la cantidad recibida y
  confirma el alta
- **THEN** se crea una fila en `SERVICIOS_SEPELIOS_INDUMENTA` para el `COD_SERVICIO_SEPELIO` del
  encabezado, y la fila se ve en la grilla

### Requirement: Edición y baja antes de confirmar el guardado
El sistema SHALL permitir quitar una fila cargada durante la sesión de carga, antes de confirmar el
guardado final del registro.

#### Scenario: Quitar una fila cargada por error
- **WHEN** el usuario quita una fila de la grilla de indumentaria
- **THEN** esa fila deja de existir en `SERVICIOS_SEPELIOS_INDUMENTA` para ese
  `COD_SERVICIO_SEPELIO`

### Requirement: Consulta de indumentaria ya registrada
El sistema SHALL mostrar en la grilla todas las filas de `SERVICIOS_SEPELIOS_INDUMENTA` ya cargadas
para el `COD_SERVICIO_SEPELIO` del encabezado.

#### Scenario: Reapertura muestra lo ya cargado
- **WHEN** se abre el formulario con un servicio que ya tiene indumentaria cargada previamente
- **THEN** la grilla muestra esas filas con su artículo (`INDUMENTARIAS`) y la cantidad recibida
