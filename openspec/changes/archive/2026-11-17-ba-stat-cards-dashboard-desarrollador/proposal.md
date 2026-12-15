**Tarea JKmate:** #6827 -- Stat cards del dashboard de desarrollador (dashboardDetallexDesarrollador)

## Why

El formulario `abm/dashboardDetallexDesarrollador` hoy muestra el combo `COMBO_DESARROLLADOR_JKSEARCH`
sin poblar y las stat cards de `HTMLBOX_STAT_CARDS_RESUMEN` con datos de ejemplo hardcodeados. Para
que un admin pueda consultar el desempeño real de cualquier desarrollador (y un desarrollador no
admin vea el suyo), hace falta conectar el combo a datos reales y que las stat cards reflejen
estadísticas reales de tickets/tareas/horas de agenda del desarrollador seleccionado.

## What Changes

- Llenar `COMBO_DESARROLLADOR_JKSEARCH` con el listado de desarrolladores, preseleccionando por
  defecto al usuario actual de la sesión. El combo mantiene su gating existente: solo se renderiza
  cuando `_usuario.ES_ADMIN = 1` (no se modifica esa condición).
- Crear un procedure y su webservice (nombre terminado en `DASH_X_DES`) que reciba
  `cod_desarrollador`/`cod_usuario` como parámetro y devuelva las estadísticas de resumen de ese
  desarrollador (tickets atendidos, tareas del backlog cerradas, tiempo de ciclo, reaperturas y
  horas cargadas), calculando las horas (de tickets y de tareas) únicamente a partir de los
  registros de agenda.
- Reemplazar el hardcode de `HTMLBOX_STAT_CARDS_RESUMEN` para pintar los datos reales devueltos por
  ese webservice, con un color distinto por cada stat card según lo que representa.
- Enlazar el evento de cambio de `COMBO_DESARROLLADOR_JKSEARCH` para que dispare la llamada al
  webservice y repinte las stat cards con los datos del desarrollador elegido.

Fuera de alcance de este change: los demás paneles del formulario (Horas por semana, En que se fue
el tiempo, Tickets donde es responsable, Sus tareas del backlog, Cumplimiento) siguen mostrando
datos de ejemplo hardcodeados — no se tocan en este change.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: los requirements "Encabezado y
  selector de desarrollador" (el combo pasa de no poblado a poblado con desarrolladores reales y
  preselección del usuario actual) y "Stat cards de resumen" (las 5 stat cards dejan de ser
  hardcodeadas y pasan a leer datos reales vía un nuevo procedure/webservice) cambian su
  comportamiento observable. El requirement "Sin conexión a datos reales en este alcance" se acota:
  ya no aplica a las stat cards de resumen, pero sigue aplicando sin cambios al resto de los
  paneles del formulario.

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/` (ruta completa
  `abm/dashboardDetallexDesarrollador`), controles `COMBO_DESARROLLADOR_JKSEARCH` y
  `HTMLBOX_STAT_CARDS_RESUMEN` (ambos ya existentes, no se crean controles nuevos).
- **Tools MCP**: `modificar_control` (para ajustar el origen de datos/evento del combo si hace
  falta), `crear_evento_control`/edición directa de `.js` en `eventos/` para el evento de cambio del
  combo y el `onLoad` que llama al webservice de stats, `linkear_webservice_formulario` para
  declarar el webservice nuevo como dependencia, y `compilar_y_previsualizar` al final de la tanda
  de cambios.
- **Cambios de BD**: se necesita un procedure nuevo (nombre terminado en `DASH_X_DES`) — sin
  esquema/tabla nuevo, solo lógica de consulta sobre tablas existentes de tickets, tareas y agenda.
  El script correspondiente se escribe en
  `db-scripts/dashboard_detallex_desarrollador/pendientes/` y espera confirmación explícita del
  desarrollador antes de ejecutarse (ver `db-scripts/README.md`).
- **Dependencias nuevas**: el webservice nuevo (`*_DASH_X_DES`) debe declararse en
  `dependencias/dependencias.json` del formulario una vez creado y linkeado.
