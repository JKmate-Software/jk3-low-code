## ADDED Requirements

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
