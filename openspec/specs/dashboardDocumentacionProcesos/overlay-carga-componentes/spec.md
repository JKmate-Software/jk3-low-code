# dashboardDocumentacionProcesos / overlay-carga-componentes Specification

## Purpose

Uso del overlay de carga compartido (`mostrarSpinnerCarga()`/`ocultarSpinnerCarga()`) en cada uno de
los componentes no-grilla de `abm/dashboardDocumentacionProcesos`, acotado al contenedor de ese
componente mientras se resuelve su webservice correspondiente.

## Requirements

### Requirement: Overlay de carga en las stat cards de "Prioridad de tickets"
La función `cargarStatsPrioridadTickets()` en `eventos/170771186-FORM_onLoad.js` SHALL mostrar el
overlay de carga compartido (`mostrarSpinnerCarga()`) acotado al contenedor
`#HTMLBOX_STATS_PRIORIDAD_TICKETS` antes de invocar `PROC_GET_STATS_PRIORIDAD_DASHD`, y SHALL
ocultarlo (`ocultarSpinnerCarga()`) cuando la llamada resuelve, tanto en éxito como en error.

#### Scenario: Carga de las stat cards de "Prioridad de tickets"
- **WHEN** el usuario entra a la vista "Prioridad de tickets" y `cargarStatsPrioridadTickets()`
  invoca `WebserviceJKMT.Ejecutar('PROC_GET_STATS_PRIORIDAD_DASHD', ...)`
- **THEN** el overlay de carga compartido queda visible sobre `#HTMLBOX_STATS_PRIORIDAD_TICKETS`
  hasta que la llamada resuelve, sin mostrar ningún valor numérico mientras tanto

#### Scenario: Error del webservice oculta el overlay igual
- **WHEN** `PROC_GET_STATS_PRIORIDAD_DASHD` devuelve un error
- **THEN** el overlay de `#HTMLBOX_STATS_PRIORIDAD_TICKETS` se oculta y se muestra el `BSAlert` de
  error ya existente, sin quedar colgado

### Requirement: Overlay de carga en las stat cards de "Consultar documentación"
La función `cargarStatsConsultarDocumentacion()` en `eventos/170771186-FORM_onLoad.js` SHALL mostrar
el overlay de carga compartido acotado al contenedor `#HTMLBOX_STATS_CONSULTAR_DOC` antes de invocar
`PROC_GET_STATS_CONSULTA_DASHD`, y SHALL ocultarlo cuando la llamada resuelve (éxito o error). El
`form.html` de estas stat cards (`STAT_CONSULTA_GUIA_USUARIO_VALOR`,
`STAT_CONSULTA_GUIA_TECNICA_VALOR`, `STAT_CONSULTA_VIDEO_VALOR`, `STAT_CONSULTA_SIN_DOC_VALOR` y sus
`_SUB`) SHALL NOT contener valores de ejemplo hardcodeados: su estado inicial (antes de la primera
carga) SHALL mostrar el placeholder neutro `"-"`, igual que las stat cards de "Prioridad de tickets".

#### Scenario: Carga de las stat cards de "Consultar documentación"
- **WHEN** el usuario entra a la vista "Consultar documentación" y
  `cargarStatsConsultarDocumentacion()` invoca
  `WebserviceJKMT.Ejecutar('PROC_GET_STATS_CONSULTA_DASHD', ...)`
- **THEN** el overlay de carga compartido queda visible sobre `#HTMLBOX_STATS_CONSULTAR_DOC` hasta
  que la llamada resuelve, sin mostrar ningún valor mock ("28 / 64", "44%", etc.) mientras tanto

#### Scenario: Estado inicial sin mock antes de la primera carga
- **WHEN** se renderiza `form.html` de `abm/dashboardDocumentacionProcesos` antes de que
  `cargarStatsConsultarDocumentacion()` se ejecute
- **THEN** `STAT_CONSULTA_GUIA_USUARIO_VALOR`, `STAT_CONSULTA_GUIA_TECNICA_VALOR`,
  `STAT_CONSULTA_VIDEO_VALOR`, `STAT_CONSULTA_SIN_DOC_VALOR` y sus `_SUB` muestran `"-"`, no un valor
  numérico de ejemplo

### Requirement: Overlay de carga en el panel "Motivo de los tickets", incluyendo cambios de período
La función `cargarMotivoTickets(periodo)` en `eventos/170771186-FORM_onLoad.js` SHALL mostrar el
overlay de carga compartido acotado al panel `#HTMLBOX_PANEL_MOTIVO_TICKETS` antes de invocar
`PROC_GET_MOTIVO_TICKETS_DASHD`, y SHALL ocultarlo cuando la llamada resuelve (éxito o error). Esto
SHALL aplicarse tanto en la carga inicial del panel como en cada cambio de período (botones "Esta
semana"/"Este mes"/"Todos"). Mientras el overlay está visible, SHALL NOT verse la barra ni la leyenda
del período anterior.

#### Scenario: Carga inicial del panel "Motivo de los tickets"
- **WHEN** se carga el formulario y `cargarMotivoTickets('SEMANA')` invoca
  `WebserviceJKMT.Ejecutar('PROC_GET_MOTIVO_TICKETS_DASHD', ...)` por primera vez
- **THEN** el overlay de carga compartido queda visible sobre `#HTMLBOX_PANEL_MOTIVO_TICKETS` hasta
  que la llamada resuelve, sin mostrar los contenedores `#BARRA_MOTIVO_TICKETS`/
  `#LEYENDA_MOTIVO_TICKETS` vacíos ni con marcadores de compilación sin reemplazar

#### Scenario: Cambio de período vuelve a mostrar el overlay
- **WHEN** el usuario cambia de "Esta semana" a "Este mes" en el selector del panel "Motivo de los
  tickets" y `cargarMotivoTickets('MES')` invoca de nuevo el webservice
- **THEN** el overlay de carga compartido vuelve a quedar visible sobre
  `#HTMLBOX_PANEL_MOTIVO_TICKETS` hasta que la nueva llamada resuelve, sin mostrar la barra/leyenda
  del período anterior ("Esta semana") mientras tanto

#### Scenario: Error del webservice oculta el overlay igual
- **WHEN** `PROC_GET_MOTIVO_TICKETS_DASHD` devuelve un error, en la carga inicial o en un cambio de
  período
- **THEN** el overlay de `#HTMLBOX_PANEL_MOTIVO_TICKETS` se oculta y se muestra el `BSAlert` de error
  ya existente, sin quedar colgado

### Requirement: Carga independiente de cada bloque
Los tres overlays (stat cards de "Prioridad de tickets", stat cards de "Consultar documentación",
panel "Motivo de los tickets") SHALL ocultarse de forma independiente apenas resuelve su propia
llamada, sin esperar a que los demás bloques terminen de cargar.

#### Scenario: Un bloque termina de cargar antes que los demás
- **WHEN** `PROC_GET_MOTIVO_TICKETS_DASHD` resuelve antes que `PROC_GET_STATS_PRIORIDAD_DASHD`
- **THEN** el overlay de `#HTMLBOX_PANEL_MOTIVO_TICKETS` se oculta de inmediato, mientras el overlay
  de `#HTMLBOX_STATS_PRIORIDAD_TICKETS` sigue visible hasta que su propia llamada resuelve
