**Tarea JKmate:** #6745 -- SP/WS reales para panel Motivo de los tickets (Dashboard Doc. Procesos)

## Why

El panel "Motivo de los tickets" (`HTMLBOX_PANEL_MOTIVO_TICKETS`) del dashboard de Documentación de
Procesos (`abm/dashboardDocumentacionProcesos`) muestra hoy una barra de 4 segmentos y su leyenda con
datos quemados en el HTML, tal como quedó documentado en
`dashboardDocumentacionProcesos/mock-vista-prioridad-tickets` para esta etapa mock. Hay que
reemplazarlo por la distribución real de tickets por tipo (`RECLAMOS.COD_TIPO_TICKET`), con un
selector de período propio (Esta semana / Este mes / Todos) para que el panel sea útil en producción.

## What Changes

- Agregar al `TEXTO` de `HTMLBOX_PANEL_MOTIVO_TICKETS` un selector de período con las opciones
  "Esta semana" / "Este mes" / "Todos", con el mismo maquetado que `SELECTOR_VISTAS_DASHD` (grupo de
  botones, no un `<select>`).
- Crear un stored procedure (sugerido `PROC_GET_MOTIVO_TICKETS_DASHD`) que reciba el período como
  parámetro y devuelva cantidad y porcentaje de `RECLAMOS` agrupados por `COD_TIPO_TICKET` /
  `TIPOS_TICKET.DESCRIPCION` para ese período.
- Crear el webservice `DATASET_PROCEDURE` asociado a ese procedure y linkearlo al formulario.
- Reemplazar el HTML hardcodeado de la barra/leyenda por un render dinámico a partir del resultado
  del webservice (misma cantidad de segmentos que tipos de ticket con datos en el período, sin forzar
  4 fijos), re-ejecutando la consulta cada vez que cambia el selector.
- **BREAKING** (solo para quien consuma el panel visualmente, no hay API externa): el contenido
  estático del panel deja de existir; a partir de este change el panel depende de datos reales.

## Capabilities

### New Capabilities
- `dashboardDocumentacionProcesos/panel-motivo-tickets-datos-reales`: selector de período (Esta
  semana / Este mes / Todos) y distribución real de tickets por tipo en el panel "Motivo de los
  tickets", alimentados por un procedure/webservice nuevo.

### Modified Capabilities
- `dashboardDocumentacionProcesos/mock-vista-prioridad-tickets`: el requisito que describe el panel
  "Motivo de los tickets" con datos mock deja de aplicar -- ese panel pasa a mostrar datos reales (el
  resto de la vista, stat cards y panel "Impacto de lo documentado", sigue mock sin cambios).

## Impact

- **Código/formulario afectado**: `abm/dashboardDocumentacionProcesos` (`COD_PROCESO_SISTEMA`
  170771186) -- control `HTMLBOX_PANEL_MOTIVO_TICKETS` (`COD_PROCESO_SISTEMA_CONTROL` 170772655):
  su `TEXTO` (agregar selector) y el evento `170771186-FORM_onLoad.js` más el/los evento/s de cambio
  del nuevo selector.
- **Tools MCP para el cambio estructural**: `modificar_control` (TEXTO del panel),
  `crear_webservice_desde_procedure` (alta del webservice `DATASET_PROCEDURE`),
  `linkear_webservice_formulario`, y `crear_evento_formulario`/edición directa de `.js` para el
  evento de cambio del selector, seguido de `compilar_y_previsualizar`.
- **Cambios de BD**: nuevo stored procedure `PROC_GET_MOTIVO_TICKETS_DASHD` (sin alterar tablas
  existentes) -- sin DDL de tabla, solo creación de procedure vía script en
  `db-scripts/dashboardDocumentacionProcesos/pendientes/`.
- **Dependencias nuevas**: el webservice generado a partir de `PROC_GET_MOTIVO_TICKETS_DASHD` deberá
  declararse en `dependencias/dependencias.json` del formulario.
