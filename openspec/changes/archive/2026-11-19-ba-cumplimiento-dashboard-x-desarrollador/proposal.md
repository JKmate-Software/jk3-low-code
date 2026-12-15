**Tarea JKmate:** #6880 -- Panel Cumplimiento en dashboardDetallexDesarrollador: reemplazar datos hardcodeados por SP + webservice

## Why

El panel "Cumplimiento" del formulario `abm/dashboardDetallexDesarrollador` quedó explícitamente
fuera de alcance en el change anterior que conectó el resto de los paneles del dashboard a datos
reales (`dashboard_detallex_desarrollador/vista-detalle-desarrollador`, requirement "Sin conexión a
datos reales en este alcance"): hoy sigue mostrando los 4 valores de ejemplo hardcodeados en el
HTML de `HTMLBOX_CUMPLIMIENTO` ("92%", "11 de 12 tareas", "1" tarea vencida, "0" tickets sin
responder). Corresponde cerrar esa brecha siguiendo el mismo patrón ya probado en los demás paneles
de este dashboard.

## What Changes

- Crear el stored procedure `PROC_GET_CUMPLIM_DASH_X_DES` (recibe `P_COD_USUARIO`, resuelve
  `V_COD_DESARROLLADOR`, contrato `RESULTADO`/`MENSAJE_ERROR`) que calcula, para el desarrollador
  seleccionado:
  - porcentaje de tareas con fecha de compromiso al cliente cumplidas a tiempo + detalle "X de Y
    tareas",
  - cantidad de tareas pendientes con fecha de compromiso vencida,
  - cantidad de tickets donde el desarrollador es responsable, el cliente espera respuesta, y
    pasaron más de 2 días sin responder.
- Crear el webservice autogenerado desde ese procedure (`crear_webservice_desde_procedure`) y
  linkearlo al formulario.
- Agregar `cargarPanelCumplimiento(codUsuario)` en
  `eventos/170771187-FORM_SCRIPTS.js` (mismo patrón que `cargarPanelTicketsResponsable`/
  `cargarPanelTareasBacklog` ya existentes en ese archivo: `WebserviceJKMT.Ejecutar()` + chequeo de
  `RESULTADO`), y reemplazar los 4 valores hardcodeados de `#cumplimiento-pct`,
  `#cumplimiento-pct-detalle`, `#cumplimiento-tareas-vencidas` y
  `#cumplimiento-tickets-sin-responder` por los datos reales devueltos.
- Invocar `cargarPanelCumplimiento(_usuario.COD_USUARIO)` desde
  `eventos/170771187-FORM_onLoad.js` y desde
  `eventos/170771187-170772709-COMBO_DESARROLLADOR_ONSELECTITEM.js`, junto a las demás llamadas de
  refresco de paneles que ya disparan esos dos eventos.
- Las 2 stat-cards del panel ("tareas vencidas", "tickets sin respuesta +2 días") pasan a usar el
  mismo mecanismo `data-stat-metrica` + `aplicarColoresStatCardsDesdeDataAttrs()` que ya usan las
  stat-cards del panel "Tickets donde es responsable" y "Sus tareas del backlog" de este mismo
  formulario (ya definido en la spec existente, sin cambios respecto a lo ya vigente).

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: el requirement "Panel
  'Cumplimiento'" deja de describir valores de ejemplo y pasa a describir datos reales obtenidos vía
  webservice (igual que ya hacen los demás paneles); el requirement "Sin conexión a datos reales en
  este alcance" se actualiza para que el panel "Cumplimiento" deje de ser la excepción y pase a la
  lista de paneles conectados a datos reales.

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/` (control
  `HTMLBOX_CUMPLIMIENTO` dentro de `PANEL_CUMPLIMIENTO`, `COD_PROCESO_SISTEMA_CONTROL`
  170772706/170772708; eventos `170771187-FORM_SCRIPTS.js`, `170771187-FORM_onLoad.js`,
  `170771187-170772709-COMBO_DESARROLLADOR_ONSELECTITEM.js`).
- **Tools MCP para el cambio estructural**: ninguna sobre el layout del control (no se toca
  diseño/estilos, solo el JS de eventos ya existentes, que se edita directo en `/eventos/`);
  `crear_webservice_desde_procedure` para dar de alta el webservice nuevo y linkearlo al
  formulario.
- **Cambios de BD**: alta de un stored procedure nuevo (`PROC_GET_CUMPLIM_DASH_X_DES`). Sin
  alteración de tablas existentes. El script SQL se escribe en
  `db-scripts/dashboard_detallex_desarrollador/pendientes/` (carpeta raíz del repo, ver
  `db-scripts/README.md`) y requiere confirmación explícita del desarrollador antes de ejecutarse.
- **Dependencias nuevas a declarar**: el webservice `PROC_GET_CUMPLIM_DASH_X_DES` debe agregarse a
  `dependencias/dependencias.json` del formulario (sección `webservices`), con su `.md` de detalle
  en `dependencias/webservices/`.
