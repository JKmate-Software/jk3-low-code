# dashboard_detallex_desarrollador / overlay-carga-componentes Specification

## Purpose

Muestra el spinner de carga estándar del sistema sobre cada panel de
`abm/dashboardDetallexDesarrollador` mientras su webservice está en vuelo, tanto en la carga inicial
del formulario como en cada refresco disparado por el cambio de desarrollador seleccionado.

## Requirements

### Requirement: Spinner sobre el panel de stat cards resumen
La función `cargarStatCardsResumen` SHALL invocar `mostrarSpinnerCarga("#HTMLBOX_STAT_CARDS_RESUMEN")`
antes de invocar el webservice `PROC_GET_RESUMEN_DASH_X_DES`, y SHALL invocar
`ocultarSpinnerCarga("#HTMLBOX_STAT_CARDS_RESUMEN")` tanto en el callback de éxito como en el de
error de esa invocación.

#### Scenario: Carga exitosa de las stat cards
- **WHEN** `cargarStatCardsResumen(codDesarrollador)` se ejecuta y `PROC_GET_RESUMEN_DASH_X_DES`
  responde con `RESULTADO = 1`
- **THEN** el spinner se muestra sobre `#HTMLBOX_STAT_CARDS_RESUMEN` antes de la invocación y se
  oculta una vez pintadas las 5 stat cards

#### Scenario: Error al cargar las stat cards
- **WHEN** `cargarStatCardsResumen(codDesarrollador)` se ejecuta y el webservice responde con error
  (callback de error o `RESULTADO != 1`)
- **THEN** el spinner se oculta igualmente sobre `#HTMLBOX_STAT_CARDS_RESUMEN`, sin quedar visible
  de forma indefinida

### Requirement: Spinner sobre el panel "Horas por semana"
La función `iniciarGraficoHorasPorSemana` SHALL invocar `mostrarSpinnerCarga("#HTMLBOX_HORAS_POR_SEMANA")`
antes de invocar el webservice `PROC_LIST_HORAS_AGENDA_SEM`, y SHALL invocar
`ocultarSpinnerCarga("#HTMLBOX_HORAS_POR_SEMANA")` tanto en el callback de éxito (al terminar
`renderizarGraficoHorasPorSemana`) como en el de error.

#### Scenario: Carga exitosa del gráfico de horas por semana
- **WHEN** `iniciarGraficoHorasPorSemana(codDesarrollador)` se ejecuta y `PROC_LIST_HORAS_AGENDA_SEM`
  responde con `RESULTADO = 1`
- **THEN** el spinner se muestra sobre `#HTMLBOX_HORAS_POR_SEMANA` antes de la invocación y se oculta
  una vez renderizado el gráfico

#### Scenario: Error al cargar el gráfico de horas por semana
- **WHEN** `iniciarGraficoHorasPorSemana(codDesarrollador)` se ejecuta y el webservice responde con
  error
- **THEN** el spinner se oculta igualmente sobre `#HTMLBOX_HORAS_POR_SEMANA`

### Requirement: Spinner sobre el panel "En que se fue el tiempo"
La función `cargarPanelEnQueSeFueElTiempo` SHALL invocar
`mostrarSpinnerCarga("#HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO")` antes de invocar el webservice
`PROC_GET_TIPOS_TAREA_DASH_X_DES`, y SHALL invocar
`ocultarSpinnerCarga("#HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO")` tanto en el callback de éxito (al terminar
`renderizarPanelEnQueSeFueElTiempo`) como en el de error.

#### Scenario: Carga exitosa del panel "En que se fue el tiempo"
- **WHEN** `cargarPanelEnQueSeFueElTiempo(codDesarrollador)` se ejecuta y
  `PROC_GET_TIPOS_TAREA_DASH_X_DES` responde con `RESULTADO = 1`
- **THEN** el spinner se muestra sobre `#HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO` antes de la invocación y se
  oculta una vez pintada la barra y la lista de detalle

#### Scenario: Error al cargar el panel "En que se fue el tiempo"
- **WHEN** `cargarPanelEnQueSeFueElTiempo(codDesarrollador)` se ejecuta y el webservice responde con
  error
- **THEN** el spinner se oculta igualmente sobre `#HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO`

### Requirement: Spinner sobre el panel "Tickets donde es responsable"
La función `cargarPanelTicketsResponsable` SHALL invocar
`mostrarSpinnerCarga("#HTMLBOX_TICKETS_RESPONSABLE")` antes de invocar el webservice
`PROC_GET_TICK_RESP_DASH_X_DES`, y SHALL invocar `ocultarSpinnerCarga("#HTMLBOX_TICKETS_RESPONSABLE")`
tanto en el callback de éxito como en el de error de esa invocación.

#### Scenario: Carga exitosa del panel de tickets responsable
- **WHEN** `cargarPanelTicketsResponsable(codDesarrollador)` se ejecuta y
  `PROC_GET_TICK_RESP_DASH_X_DES` responde con `RESULTADO = 1`
- **THEN** el spinner se muestra sobre `#HTMLBOX_TICKETS_RESPONSABLE` antes de la invocación y se
  oculta una vez pintados los valores del panel

#### Scenario: Error al cargar el panel de tickets responsable
- **WHEN** `cargarPanelTicketsResponsable(codDesarrollador)` se ejecuta y el webservice responde con
  error
- **THEN** el spinner se oculta igualmente sobre `#HTMLBOX_TICKETS_RESPONSABLE`

### Requirement: Spinner sobre el panel "Sus tareas del backlog"
La función `cargarPanelTareasBacklog` SHALL invocar `mostrarSpinnerCarga("#HTMLBOX_TAREAS_BACKLOG")`
antes de invocar el webservice `PROC_GET_BACKLOG_DASH_X_DES`, y SHALL invocar
`ocultarSpinnerCarga("#HTMLBOX_TAREAS_BACKLOG")` tanto en el callback de éxito como en el de error de
esa invocación.

#### Scenario: Carga exitosa del panel de tareas del backlog
- **WHEN** `cargarPanelTareasBacklog(codDesarrollador)` se ejecuta y `PROC_GET_BACKLOG_DASH_X_DES`
  responde con `RESULTADO = 1`
- **THEN** el spinner se muestra sobre `#HTMLBOX_TAREAS_BACKLOG` antes de la invocación y se oculta
  una vez pintados los valores del panel

#### Scenario: Error al cargar el panel de tareas del backlog
- **WHEN** `cargarPanelTareasBacklog(codDesarrollador)` se ejecuta y el webservice responde con error
- **THEN** el spinner se oculta igualmente sobre `#HTMLBOX_TAREAS_BACKLOG`

### Requirement: Spinner sobre el panel "Cumplimiento"
La función `cargarPanelCumplimiento` SHALL invocar `mostrarSpinnerCarga("#HTMLBOX_CUMPLIMIENTO")`
antes de invocar el webservice `PROC_GET_CUMPLIM_DASH_X_DES`, y SHALL invocar
`ocultarSpinnerCarga("#HTMLBOX_CUMPLIMIENTO")` tanto en el callback de éxito como en el de error
(incluyendo el caso `RESULTADO != 1`, que hoy ya deja las 3 estadísticas en `"-"` sin `BSAlert`).

#### Scenario: Carga exitosa del panel de cumplimiento
- **WHEN** `cargarPanelCumplimiento(codDesarrollador)` se ejecuta y `PROC_GET_CUMPLIM_DASH_X_DES`
  responde con `RESULTADO = 1`
- **THEN** el spinner se muestra sobre `#HTMLBOX_CUMPLIMIENTO` antes de la invocación y se oculta una
  vez pintadas las 3 estadísticas

#### Scenario: Error o sin dato en el panel de cumplimiento
- **WHEN** `cargarPanelCumplimiento(codDesarrollador)` se ejecuta y el webservice responde con error,
  o responde con `RESULTADO != 1`
- **THEN** el spinner se oculta igualmente sobre `#HTMLBOX_CUMPLIMIENTO`, aunque las 3 estadísticas
  queden en `"-"`

### Requirement: Reaparición del spinner en cada refresco por cambio de desarrollador
Cuando `COMBO_DESARROLLADOR` dispara su `onSelectItem` y vuelve a invocar las 6 funciones de carga de
panel (`cargarStatCardsResumen`, `iniciarGraficoHorasPorSemana`, `cargarPanelEnQueSeFueElTiempo`,
`cargarPanelTicketsResponsable`, `cargarPanelTareasBacklog`, `cargarPanelCumplimiento`) con el nuevo
`codDesarrollador` seleccionado, cada una de ellas SHALL volver a mostrar y ocultar su spinner de
carga correspondiente de la misma forma que en la carga inicial del formulario — el spinner NO SHALL
limitarse a aparecer solo una vez en el `onLoad` inicial.

#### Scenario: Cambio de desarrollador en el combo
- **WHEN** el usuario selecciona un desarrollador distinto en `COMBO_DESARROLLADOR` y se dispara su
  `onSelectItem`
- **THEN** los 6 paneles del dashboard vuelven a mostrar su spinner de carga mientras su webservice
  correspondiente está en vuelo, y lo ocultan al resolver (éxito o error), igual que en la carga
  inicial
