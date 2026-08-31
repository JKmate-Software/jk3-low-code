## ADDED Requirements

### Requirement: Alineación de los paneles de estadísticas debajo del botón de refresco
El formulario Consulta de Comprobantes SHALL mostrar los 3 paneles del tab "Estadisticas" ("Pendientes por generar", "Pendientes por presentar" y "Mínimos requeridos por lote") alineados entre sí en una misma fila, ubicada completamente debajo del botón de refresco (`btnRefrescarEstadisticas`).

#### Scenario: Los 3 paneles quedan alineados en una fila propia debajo del botón
- **WHEN** el usuario abre el formulario Consulta de Comprobantes y se posiciona en el tab "Estadisticas"
- **THEN** los paneles "Pendientes por generar", "Pendientes por presentar" y "Mínimos requeridos por lote" aparecen en la misma fila horizontal, con el mismo margen superior entre sí, y esa fila está completamente debajo del botón `btnRefrescarEstadisticas` (ningún panel comparte fila con el botón)

#### Scenario: El botón conserva su ancho y posición actuales
- **WHEN** el usuario se posiciona en el tab "Estadisticas"
- **THEN** el botón `btnRefrescarEstadisticas` sigue apareciendo arriba de los 3 paneles, con un ancho equivalente a un tercio del ancho de pantalla (`col-md-4`), sin cambios respecto del comportamiento vigente
