**Tarea JKmate:** #6830 -- Panel "En que se fue el tiempo" (dashboardDetallexDesarrollador) con datos reales por tipo de tarea

## Why

El panel "En que se fue el tiempo" del formulario `abm/dashboardDetallexDesarrollador` muestra hoy
5 categorías de ejemplo con horas y porcentajes hardcodeados en el HTML del control
`HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO`. El resto del dashboard ya migró a datos reales en los paneles
"Horas por semana" y las stat cards de resumen; corresponde hacer lo mismo con este panel,
agrupando por tipo de tarea real (`TIPO_ASIGNACION_JK3`) en vez de categorías inventadas.

## What Changes

- Nuevo stored procedure + webservice autogenerado (nombre terminado en `_DASH_X_DES`, patrón
  `PROC_GET_RESUMEN_DASH_X_DES`) que recibe `P_COD_USUARIO` y devuelve, para cada fila de
  `TIPO_ASIGNACION_JK3`, las horas trabajadas por ese desarrollador en los últimos 30 días (0 si no
  tiene horas cargadas en ese tipo).
- Nueva función JS propia en `eventos/170771187-FORM_SCRIPTS.js` que llama al webservice, calcula el
  porcentaje de cada tipo de tarea en el cliente (horas de esa categoría / total de horas) y repinta
  `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO` (barra segmentada + lista de categorías), manteniendo el estilo
  visual actual.
- Esa función se dispara en `FORM_onLoad` (usuario preseleccionado) y en el `onSelectItem` de
  `COMBO_DESARROLLADOR`, igual patrón que `cargarStatCardsResumen`/`iniciarGraficoHorasPorSemana`.
- Se agrega la clase Bootstrap `pt-2` a `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO`.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: el panel "En que se fue el tiempo"
  deja de mostrar categorías y valores de ejemplo hardcodeados y pasa a mostrar horas/porcentajes
  reales por tipo de tarea (`TIPO_ASIGNACION_JK3`) del desarrollador seleccionado, obtenidos vía
  `WebserviceJKMT.Ejecutar()` contra el nuevo webservice `_DASH_X_DES`, recalculándose al cambiar
  `COMBO_DESARROLLADOR`. La excepción de "paneles que no llaman webservice" (hoy limitada a "Horas
  por semana" y las stat cards) se amplía para incluir también este panel.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador`
  - Control `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO` (COD_PROCESO_SISTEMA_CONTROL 170772701): se modifica
    con la tool MCP `modificar_control` (propiedad `RESPONSIVE`/clases y contenido base).
  - `eventos/170771187-FORM_onLoad.js`: edición directa (evento ya existente) para agregar el
    llamado a la nueva función.
  - `eventos/170771187-170772709-COMBO_DESARROLLADOR_ONSELECTITEM.js`: edición directa (evento ya
    existente) para agregar el mismo llamado.
  - `eventos/170771187-FORM_SCRIPTS.js`: edición directa (evento ya existente) para agregar la nueva
    función JS.
- **Tools MCP para el cambio estructural**: `modificar_control` (clase `pt-2` y contenido inicial del
  HTMLBOX), `crear_webservice_desde_procedure` (una vez creado el procedure en BD), seguido de
  `compilar_y_previsualizar`.
- **Cambios de BD**: nuevo stored procedure (nombre terminado en `_DASH_X_DES`). El script se escribe
  en `db-scripts/dashboardDetallexDesarrollador/pendientes/` y requiere confirmación explícita del
  desarrollador antes de ejecutarse contra la base — sin cambios de esquema de tablas (solo
  SELECT sobre `TIPO_ASIGNACION_JK3`, `HORARIOS_DESARROLLADORES`, `ASIGNACION_JK3`, `USUARIOS`).
- **Dependencias nuevas a declarar en `dependencias/dependencias.json`**: el nuevo webservice
  `_DASH_X_DES` debe linkearse al formulario (`linkear_webservice_formulario`) una vez creado,
  mostrando tabla + pidiendo confirmación explícita antes de linkear.
