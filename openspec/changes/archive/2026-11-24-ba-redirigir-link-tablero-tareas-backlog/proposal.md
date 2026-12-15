**Tarea JKmate:** #6882 -- Redirigir "Ver en el tablero de tareas" a misTareas filtrado por desarrollador (admin)

## Why

En `abm/dashboardDetallexDesarrollador`, el panel "Sus tareas del backlog" tiene un link fijo "Ver
en el tablero de tareas" que hoy navega siempre a `/abm/misTareas` sin ningún filtro. Un admin que
está mirando el detalle de otro desarrollador (vía `COMBO_DESARROLLADOR`) y hace click en ese link
termina viendo su propio tablero en `misTareas`, no el del desarrollador que estaba analizando —
`misTareas` ya soporta filtrar por desarrollador vía query string (`misTareas/filtro-desarrollador-admin`),
pero el dashboard nunca se lo pasa.

## What Changes

- El link "Ver en el tablero de tareas" del panel "Sus tareas del backlog" SHALL navegar a
  `/abm/misTareas?desarrollador=<COD_DESARROLLADOR>&desarrolladorNombre=<NOMBRE_DESARROLLADOR>`
  cuando `_usuario.ES_ADMIN == 1`, usando el desarrollador actualmente seleccionado en
  `COMBO_DESARROLLADOR` (no el propio usuario logueado).
- Para un usuario no-admin, el link SHALL seguir apuntando a `/abm/misTareas` sin ningún filtro,
  igual que hoy.
- Dado que `COMBO_DESARROLLADOR` trabaja en el dominio `COD_USUARIO` (no `COD_DESARROLLADOR`), se
  resuelve el `COD_DESARROLLADOR`/nombre real del desarrollador seleccionado a partir de los datos
  ya disponibles del combo/paneles, sin pedirle nada nuevo a `misTareas`.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: el requirement del panel "Sus
  tareas del backlog" (link "Ver en el tablero de tareas") pasa de navegar siempre a
  `/abm/misTareas` sin filtro, a navegar con `desarrollador`/`desarrolladorNombre` en la query
  string cuando el usuario es admin.

## Impact

- Código/formulario afectado: `abm/dashboardDetallexDesarrollador` (COD_PROCESO_SISTEMA 170771187) —
  control `HTMLBOX_TAREAS_BACKLOG` (170772705, panel `PANEL_TAREAS_BACKLOG` 170772704, link
  `#link-ver-tablero-tareas`) y, si hace falta resolver el `COD_DESARROLLADOR` desde el combo, el
  evento `eventos/170771187-170772709-COMBO_DESARROLLADOR_ONSELECTITEM.js` y/o `FORM_SCRIPTS.js` del
  mismo formulario.
- Tools MCP: `modificar_control`/edición directa del `.js` de un evento ya existente (según dónde
  termine viviendo la lógica), seguido de `compilar_y_previsualizar`.
- Cambios de BD: sin cambios de esquema — no se crea ni modifica ningún SP/tabla; si hiciera falta
  un campo adicional de `COD_DESARROLLADOR` que hoy no devuelve `PROC_GET_BACKLOG_DASH_X_DES` /
  `PROC_GET_RESUMEN_DASH_X_DES`, eso se evalúa en diseño (ver design.md), no se asume de entrada.
- Dependencias nuevas: ninguna (no se consume un webservice/browser/reporte nuevo).
- `abm/misTareas` (COD_PROCESO_SISTEMA 170421183) no se modifica — el soporte de `desarrollador`/
  `desarrolladorNombre` por query string ya existe (`misTareas/filtro-desarrollador-admin`).
