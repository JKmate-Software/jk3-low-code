**Tarea JKmate:** #6875 -- Dashboard Detalle x Desarrollador: spacing, colores por stat-card, data real e icono de link

## Why

El panel "Sus tareas del backlog" de `abm/dashboardDetallexDesarrollador` quedó con datos de ejemplo
hardcodeados (5/4/1) desde que se armó la vista inicial, con un estado "Bloqueada" que ya no refleja
la terminología real de `misTareas` (`ESTADO_ASIGNACION`), colores inline por `border-top` en vez del
mecanismo centralizado que ya usan las otras stat-cards del mismo formulario, y dos detalles de
spacing/iconografía que quedaron inconsistentes con el resto del dashboard. Corresponde cerrar esa
brecha ahora que el resto del formulario (resumen, horas por semana, tickets donde es responsable) ya
se migró a datos reales.

## What Changes

- Spacing: el `<span>` auxiliar del panel "Sus tareas del backlog" pasa de `mb-3` a `my-2`, y el
  `<p>` de título de cada stat-card de ese panel pasa de `mb-1` a `my-2` (mismo patrón que ya usa el
  panel "Tickets donde es responsable").
- Colores por stat-card: las 3 stat-cards del panel ("Pendiente por iniciar", "Iniciado",
  "Reabierta") dejan de usar `border-top` inline y pasan a resolver su color vía
  `data-stat-metrica` + `COLORES_METRICA_STATCARD` / `aplicarColoresStatCardsDesdeDataAttrs()` (el
  mismo mecanismo centralizado de `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` que ya usan
  `HTMLBOX_STAT_CARDS_RESUMEN` y el panel "Tickets donde es responsable" de este mismo formulario).
- Reemplazo de estado: la stat-card "Bloqueada" se reemplaza por una de "Reabierta" (alineado a los
  estados reales de `ESTADO_ASIGNACION` en `misTareas`).
- Icono del link: el link "Ver en el tablero de tareas ->" pasa a mostrar
  `<div class="icon-corner-down-right"></div>` inmediatamente antes del texto, sin la flecha `->`.
- Se quita el `border-top` del último `<div>` del componente (el que envuelve el link al tablero).
- Data real: se reemplazan los valores de ejemplo del panel por datos reales, obtenidos vía un
  procedure + webservice nuevos terminados en `_DASH_X_DES` (`PROC_GET_BACKLOG_DASH_X_DES`), que
  devuelven la cantidad de tareas del backlog del desarrollador seleccionado por estado
  (pendiente por iniciar / iniciado / reabierta). Mientras el webservice no respondió (o no hay dato
  para un stat puntual), el valor mostrado SHALL ser `"-"`, nunca un número ficticio.

## Capabilities

### Modified Capabilities

- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: el Requirement del panel "Sus
  tareas del backlog" deja de describir valores de ejemplo y pasa a exigir datos reales,
  color por `data-stat-metrica` y el estado "Reabierta" en vez de "Bloqueada"; y el Requirement que
  excluye a ese panel de invocar webservices deja de incluirlo en la lista de excepciones.

## Impact

- **Formulario**: `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/` — control
  `HTMLBOX_TAREAS_BACKLOG` (`#170772705`, dentro del panel `PANEL_TAREAS_BACKLOG` `#170772704`).
  Cambios de estructura (si el control requiere props nuevas para los nuevos `data-stat-metrica`) se
  hacen con `modificar_control` (tool MCP), nunca editando `form.json`/`form.html` a mano.
- **Plantilla**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` — se agregan 3 entradas nuevas a
  `COLORES_METRICA_STATCARD` (claves para "pendiente por iniciar" / "iniciado" / "reabierta" del
  backlog), siguiendo el mismo patrón ya usado para las claves de `dashboardDetallexDesarrollador`
  existentes en ese diccionario.
- **Eventos**: JS de carga del panel en `eventos/` del formulario (reemplazar el pintado de valores
  de ejemplo por la llamada a `WebserviceJKMT.Ejecutar()` sobre el webservice nuevo, aplicando
  `"-"` como default).
- **Cambios de BD**: nuevo stored procedure `PROC_GET_BACKLOG_DASH_X_DES` — sin alterar tablas
  existentes. El script se escribe en
  `db-scripts/dashboardDetallexDesarrollador/pendientes/` (ver sección "Seguridad de datos" de
  `CLAUDE.md`), nunca se ejecuta directo.
  Webservice nuevo (`DATASET_PROCEDURE` sobre ese procedure) vía `crear_webservice_desde_procedure`.
- **Dependencias nuevas**: el webservice nuevo debe declararse en
  `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/dependencias/dependencias.json` (linkeo
  con confirmación explícita, ver `skills/detectar_dependencias_faltantes.md`).
- **Sin impacto en otros formularios**: `PROC_GET_BACKLOG_DASH_X_DES` es un procedure nuevo, no hay
  consumidores previos que medir con `JKMT_DONDE_SE_USA`.
