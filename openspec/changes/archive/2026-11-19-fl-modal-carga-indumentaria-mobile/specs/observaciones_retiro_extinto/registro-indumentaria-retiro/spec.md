## MODIFIED Requirements

### Requirement: Alta de indumentaria recibida
El sistema SHALL permitir agregar filas a `SERVICIOS_SEPELIOS_INDUMENTA` (`COD_SERVICIO_SEPELIO`,
`COD_INDUMENTARIA`, `CANT_RECIBIDA`, `OBSERVACIONES`) para el servicio del encabezado, eligiendo el
articulo desde el catalogo `INDUMENTARIAS`, a traves de una modal de carga (no editando una fila
inline en la grilla).

#### Scenario: Agregar un accesorio recibido
- **WHEN** el usuario toca el boton "Agregar indumentaria", se abre una modal, elige un articulo del
  catalogo `INDUMENTARIAS` (busqueda via `BrowserIndumentariaFormIndumentaria`), indica la cantidad
  recibida y confirma con el boton "Agregar" de la modal
- **THEN** se crea una fila en `SERVICIOS_SEPELIOS_INDUMENTA` para el `COD_SERVICIO_SEPELIO` del
  encabezado, la fila se ve en la grilla `INDUMENTARIAS` y la modal se cierra

#### Scenario: Cargar indumentaria desde un celular sin scroll horizontal
- **WHEN** el formulario se abre en una pantalla de ancho mobile y el usuario toca "Agregar
  indumentaria"
- **THEN** los campos de carga (articulo, cantidad recibida, entregado por, observacion) se muestran
  apilados dentro de la modal, sin requerir scroll horizontal para completarlos
