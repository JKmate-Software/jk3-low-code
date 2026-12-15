# consulta-comprobantes-estadisticas Specification

## Purpose

Permite a los operadores actualizar manualmente el tab Estadisticas del formulario Consulta de Comprobantes con un solo clic, sin recargar el formulario completo ni perder los filtros aplicados en las grillas.

## Requirements

### Requirement: Botón de refresco del tab Estadisticas
El formulario Consulta de Comprobantes SHALL exponer un control `BUTTON` en el tab "Estadisticas", ubicado arriba de los 3 bloques (Generadas/Pendientes/Mínimos) y con un ancho de un tercio de pantalla, cuyo único efecto sea recalcular y repoblar los 13 valores de esos bloques.

#### Scenario: El botón está visible arriba de los bloques de estadísticas, ocupando un tercio de pantalla
- **WHEN** el usuario abre el formulario Consulta de Comprobantes y se posiciona en el tab "Estadisticas"
- **THEN** el botón de refresco aparece visible arriba de los bloques Generadas/Pendientes/Mínimos, con un ancho equivalente a un tercio del ancho de pantalla (`col-md-4`)

#### Scenario: Clic en el botón repuebla las estadísticas sin recargar el formulario
- **WHEN** el usuario hace clic en el botón de refresco
- **THEN** el sistema vuelve a ejecutar `llenarEstadisticas()` y actualiza los 13 valores de Generadas/Pendientes/Mínimos, sin recargar la página ni el resto del formulario

#### Scenario: El refresco no afecta otros controles ni pierde filtros
- **WHEN** el usuario hace clic en el botón de refresco
- **THEN** ni la grilla principal (`G_COMPROBANTES`), ni la grilla de devueltos (`G_DEVUELTOS2`), ni los filtros aplicados en ellas, ni el comportamiento de `Btn_regenerar`, `btnRegenerarTodos` o `btnExportar` cambian como consecuencia de ese clic

### Requirement: Alineación de los paneles de estadísticas debajo del botón de refresco
El formulario Consulta de Comprobantes SHALL mostrar los 3 paneles del tab "Estadisticas" ("Pendientes por generar", "Pendientes por presentar" y "Mínimos requeridos por lote") alineados entre sí en una misma fila, ubicada completamente debajo del botón de refresco (`btnRefrescarEstadisticas`).

#### Scenario: Los 3 paneles quedan alineados en una fila propia debajo del botón
- **WHEN** el usuario abre el formulario Consulta de Comprobantes y se posiciona en el tab "Estadisticas"
- **THEN** los paneles "Pendientes por generar", "Pendientes por presentar" y "Mínimos requeridos por lote" aparecen en la misma fila horizontal, con el mismo margen superior entre sí, y esa fila está completamente debajo del botón `btnRefrescarEstadisticas` (ningún panel comparte fila con el botón)

#### Scenario: El botón conserva su ancho y posición actuales
- **WHEN** el usuario se posiciona en el tab "Estadisticas"
- **THEN** el botón `btnRefrescarEstadisticas` sigue apareciendo arriba de los 3 paneles, con un ancho equivalente a un tercio del ancho de pantalla (`col-md-4`), sin cambios respecto del comportamiento vigente
