**Tarea JKmate:** #6871 — Dashboard Detalle x Desarrollador: ajustes de layout en panel Tickets responsable + datos reales

## Why

El panel "Tickets donde es responsable" de `abm/dashboardDetallexDesarrollador` quedó con datos de
ejemplo hardcodeados en el HTML (conteos y tiempo promedio de primera respuesta) y con colores de
stat-card en estilo inline, mientras que el panel hermano `HTMLBOX_STAT_CARDS_RESUMEN` del mismo
formulario ya usa el mecanismo centralizado de color de la plantilla "Portal de Tickets". Hay que
terminarlo: ajustar 3 detalles de espaciado/layout y reemplazar los valores mock por datos reales
del desarrollador seleccionado.

## What Changes

- Cuatro ajustes de CSS/layout dentro de `HTMLBOX_TICKETS_RESPONSABLE` (control 170772703): `my-2`
  en vez de `mb-3`/`mb-1` en los textos auxiliares de las stat-cards, los dos `<span>` del tiempo
  promedio de primera respuesta (valor + comparativo) en la misma línea, y sacar la clase
  `border-top` del último `<div class="d-flex align-items-center justify-content-between border-top
  pt-2">` del panel (queda `d-flex align-items-center justify-content-between pt-2`).
- Las 3 stat-cards de ese panel pasan de `style="border-top: 3px solid #HEX"` inline a
  `data-stat-metrica="<clave>"` + `COLORES_METRICA_STATCARD` / `aplicarColoresStatCardsDesdeDataAttrs()`
  (mismo mecanismo que `HTMLBOX_STAT_CARDS_RESUMEN`), preservando los colores actuales.
- Nuevo stored procedure y webservice (`PROC_GET_TICKETS_RESP_DASH_X_DES`, a confirmar nombre final)
  que calculan, para el desarrollador seleccionado: tickets abiertos hoy donde es responsable,
  "esperan su respuesta", "con tarea en curso", "esperan al cliente", tiempo promedio de primera
  respuesta y su delta contra el promedio histórico del desarrollador.
- El `onLoad` del formulario invoca ese webservice (vía `WebserviceJKMT.Ejecutar()`) y pinta los
  valores reales en el panel, reemplazando los valores de ejemplo. Al cambiar el desarrollador
  seleccionado en `COMBO_DESARROLLADOR` (solo visible para admin), el panel se recalcula.

## Capabilities

### New Capabilities

(ninguna — el cambio es sobre comportamiento ya cubierto por la capability existente del formulario)

### Modified Capabilities

- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: el requirement que describe el
  panel "Tickets donde es responsable" deja de usar valores de ejemplo y pasa a mostrar datos reales
  obtenidos vía `WebserviceJKMT.Ejecutar()` (igual que ya ocurre con "Horas por semana" y "En que se
  fue el tiempo"); el requirement que prohíbe invocar webservices para ese panel se ajusta para
  reflejar la excepción nueva.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/` —
  control HTMLBOX `#HTMLBOX_TICKETS_RESPONSABLE` (170772703, dentro de `#PANEL_TICKETS_RESPONSABLE`
  170772702) y evento `eventos/170771187-FORM_onLoad.js` (o `170771187-FORM_SCRIPTS.js`, según dónde
  ya viva la lógica de `PROC_GET_RESUMEN_DASH_X_DES`/`PROC_GET_TIPOS_TAREA_DASH_X_DES`).
- **Tools MCP**: `modificar_control` para el HTML/CSS del HTMLBOX (form.json/form.html son de solo
  lectura); `crear_webservice_desde_procedure` + `linkear_webservice_formulario` para el webservice
  nuevo; `compilar_y_previsualizar` tras los cambios de estructura.
- **Cambios de BD**: nuevo stored procedure `PROC_GET_TICKETS_RESP_DASH_X_DES` (nombre a confirmar) —
  va como script en `db-scripts/dashboardDetallexDesarrollador/pendientes/`, sin ejecutarse directo
  contra la base hasta confirmación explícita del desarrollador.
- **Dependencias nuevas**: el webservice nuevo se declara en
  `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/dependencias/dependencias.json`.
