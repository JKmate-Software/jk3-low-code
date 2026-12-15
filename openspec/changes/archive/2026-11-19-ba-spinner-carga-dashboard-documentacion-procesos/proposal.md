**Tarea JKmate:** #6839 -- Usar spinner de carga en stat-cards y panel de motivo de tickets de dashboardDocumentacionProcesos

## Why

En `abm/dashboardDocumentacionProcesos`, las stat-cards de "Prioridad de tickets" y "Consultar
documentacion" y el panel "Motivo de los tickets" piden sus datos a webservices sin mostrar ningun
indicador de carga. Esto hace que, mientras se espera la respuesta, se vean datos mock hardcodeados
("28 / 64", "44%") en las stat-cards de "Consultar documentacion" o un panel vacio/roto en "Motivo de
los tickets" -- dando la falsa impresion de un dato real incorrecto o de un bug visual. Las grillas
del mismo formulario ya resuelven esto con el overlay de carga compartido
(`mostrarSpinnerCarga()`/`ocultarSpinnerCarga()`); falta aplicar el mismo patron a estos tres bloques.

## What Changes

- `cargarStatsPrioridadTickets()`, `cargarStatsConsultarDocumentacion()` y
  `cargarMotivoTickets(periodo)` (en `eventos/170771186-FORM_onLoad.js`) pasan a mostrar el overlay de
  carga compartido sobre su contenedor antes de invocar su webservice, y a ocultarlo cuando la llamada
  resuelve (éxito o error) -- igual que ya hacen `GRID_PRIORIDAD_DOC_PROC`/`GRID_CONSULTAR_DOC_PROC`.
- El overlay de "Motivo de los tickets" vuelve a mostrarse en cada cambio de período (botones "Esta
  semana"/"Este mes"/"Todos"), no solo en la carga inicial, y mientras está visible no debe verse la
  barra/leyenda del período anterior.
- Los valores mock hardcodeados en `form.html` de las stat-cards de "Consultar documentacion"
  (`STAT_CONSULTA_GUIA_USUARIO_VALOR`, `STAT_CONSULTA_GUIA_TECNICA_VALOR`,
  `STAT_CONSULTA_VIDEO_VALOR`, `STAT_CONSULTA_SIN_DOC_VALOR` y sus `_SUB`) se reemplazan por un
  placeholder neutro `"-"`, igual que ya tienen las stat-cards de "Prioridad de tickets".

## Capabilities

### New Capabilities
- `dashboardDocumentacionProcesos/overlay-carga-componentes`: overlay de carga compartido
  (`mostrarSpinnerCarga()`/`ocultarSpinnerCarga()`) acotado a cada uno de los tres bloques (stat-cards
  de "Prioridad de tickets", stat-cards de "Consultar documentacion", panel "Motivo de los tickets")
  mientras se resuelve su webservice correspondiente, incluyendo cada cambio de período del panel de
  motivo -- mismo nombre de capability que ya usan `dashboardTicketsCliente`, `dashboard_desarrollo` y
  `agendaEventoTickets` para este mismo patrón.

### Modified Capabilities
(ninguna -- las specs existentes de este formulario no definen el estado inicial/de carga de estos
tres bloques, asi que no hay requisito previo que esta capability contradiga)

## Impact

- Código/formulario afectado: `abm/dashboardDocumentacionProcesos`
  (`170771186-dashboardDocumentacionProcesos`), archivo `eventos/170771186-FORM_onLoad.js` (evento ya
  existente -- se edita directo el `.js`).
- Tools MCP: `modificar_control` sobre `STAT_CONSULTA_GUIA_USUARIO_VALOR`,
  `STAT_CONSULTA_GUIA_TECNICA_VALOR`, `STAT_CONSULTA_VIDEO_VALOR`, `STAT_CONSULTA_SIN_DOC_VALOR` y sus
  `_SUB` (placeholder "-"), seguido de `compilar_y_previsualizar` según protocolo del formulario.
- Cambios de BD: sin cambios de esquema.
- Dependencias nuevas: ninguna -- reutiliza `mostrarSpinnerCarga()`/`ocultarSpinnerCarga()`, ya
  definido en `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` y ya linkeado/usado por este mismo
  formulario para sus grillas.
