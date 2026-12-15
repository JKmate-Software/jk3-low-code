## Purpose

Define el comportamiento para registrar, al momento del retiro, los accesorios y la vestimenta que
el fallecido lleva puestos, reemplazando el campo de texto libre del control en papel por un
registro estructurado por artículo sobre `SERVICIOS_SEPELIOS_INDUMENTA`.

## Requirements

### Requirement: Alta de indumentaria recibida
El sistema SHALL permitir agregar filas a `SERVICIOS_SEPELIOS_INDUMENTA` (`COD_SERVICIO_SEPELIO`,
`COD_INDUMENTARIA`, `CANT_RECIBIDA`, `OBSERVACIONES`) para el servicio del encabezado, eligiendo el
artículo desde el catálogo `INDUMENTARIAS`, a través de una modal de carga (no editando una fila
inline en la grilla).

#### Scenario: Agregar un accesorio recibido
- **WHEN** el usuario toca el botón "Agregar indumentaria", se abre una modal, elige un artículo del
  catálogo `INDUMENTARIAS` (búsqueda vía `BrowserIndumentariaFormIndumentaria`), indica la cantidad
  recibida y confirma con el botón "Agregar" de la modal
- **THEN** se crea una fila en `SERVICIOS_SEPELIOS_INDUMENTA` para el `COD_SERVICIO_SEPELIO` del
  encabezado, la fila se ve en la grilla `INDUMENTARIAS` y la modal se cierra

#### Scenario: Cargar indumentaria desde un celular sin scroll horizontal
- **WHEN** el formulario se abre en una pantalla de ancho mobile y el usuario toca "Agregar
  indumentaria"
- **THEN** los campos de carga (artículo, cantidad recibida, entregado por, observación) se muestran
  apilados dentro de la modal, sin requerir scroll horizontal para completarlos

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

### Requirement: Etiqueta del buscador de indumentaria en la modal de carga
El buscador de la modal `MODAL_AGREGAR_INDUMENTARIA` (`MODAL_INDUM_ARTICULO`,
`COD_PROCESO_SISTEMA_CONTROL` 11258318) SHALL mostrarse con la etiqueta "Indumentaria", sin cambiar su
comportamiento de búsqueda.

#### Scenario: Abrir la modal de carga
- **WHEN** el usuario toca "Agregar indumentaria" y se abre `MODAL_AGREGAR_INDUMENTARIA`
- **THEN** la etiqueta del buscador `MODAL_INDUM_ARTICULO` dice "Indumentaria" y ya no "Articulo"

#### Scenario: Buscar una indumentaria desde el buscador renombrado
- **WHEN** el usuario usa el botón de búsqueda de `MODAL_INDUM_ARTICULO`
- **THEN** se dispara `MODAL_INDUM_ARTICULO_CLICKBUSCAR` y se abre
  `BrowserIndumentariaFormIndumentaria`, igual que antes del cambio
