**Tarea JKmate:** #6684 -- Dashboard documentacion procesos: grilla prioridad con data ficticia y reordenar panel inferior sin carrusel

## Why

La grilla "Prioridad por tickets" del dashboard de documentación de procesos todavía depende de un
stored procedure (`PROC_GET_PROCESOS_DASHD`) que no está listo/estable para esta etapa. Para poder
avanzar la demo/validación del layout sin bloquearse en el backend, la grilla pasa a alimentarse con
data ficticia (mismo patrón ya usado en la otra vista del formulario), liberando además espacio
horizontal (grilla a ancho completo) y simplificando el panel "Impacto de lo documentado" (se saca el
carrusel, que hoy no aporta valor y complica el mantenimiento del HTML).

## What Changes

- La grilla `GRID_PRIORIDAD_DOC_PROC` deja de llamar a `WebserviceJKMT.Ejecutar('PROC_GET_PROCESOS_DASHD', ...)` y pasa a llenarse con un array de data ficticia en `eventos/170771186-FORM_onLoad.js`, con el mismo patrón que `mockGridConsultarDocProc`. **BREAKING** (para esta vista): ya no hay llamada de red real a ese webservice.
- La columna que contiene la grilla (`COL_GRID_PRIORIDAD_DASHD`) pasa de `col-md-8` a `col-12` (grilla a ancho completo).
- Los paneles "Impacto de lo documentado" y "Motivo de los tickets", hoy apilados verticalmente en una columna común (`col-md-4`), pasan a una fila nueva debajo de la grilla, lado a lado: `col-md-8` y `col-md-4` respectivamente.
- Se elimina por completo el carrusel Bootstrap dentro de "Impacto de lo documentado" (`#carousel-impacto-documentado`, `carousel-item`, flechas `carousel-control-prev/next`, indicadores `ol.carousel-indicators`); los 3 procesos de ejemplo pasan a mostrarse como bloque estático, sin scroll ni navegación.

## Capabilities

### New Capabilities
(ninguna — este change solo modifica comportamiento ya especificado para este formulario)

### Modified Capabilities
- `dashboardDocumentacionProcesos/grilla-prioridad-tickets`: el requirement de que la grilla obtenga sus filas vía `WebserviceJKMT.Ejecutar()` contra un procedure real pasa a data ficticia hardcodeada en el JS del formulario (ningún llamado de red para esta grilla).
- `dashboardDocumentacionProcesos/mock-vista-prioridad-tickets`: cambia el layout de los paneles "Impacto de lo documentado" y "Motivo de los tickets" (de apilados en una columna a una fila con dos columnas `col-md-8`/`col-md-4`) y se quita la funcionalidad de carrusel del panel "Impacto de lo documentado".

## Impact

- **Formulario/código afectado**: `abm/dashboardDocumentacionProcesos` (COD_PROCESO_SISTEMA 170771186), vista "Prioridad por tickets".
  - `eventos/170771186-FORM_onLoad.js` (líneas 43-55 reemplazadas: bloque `WebserviceJKMT.Ejecutar('PROC_GET_PROCESOS_DASHD', ...)` → array mock, mismo patrón que `mockGridConsultarDocProc`, líneas 69-75).
  - Control `COL_GRID_PRIORIDAD_DASHD`: propiedad `RESPONSIVE` de `col-md-8` a `col-12`.
  - Controles `HTMLBOX_PANEL_IMPACTO_DOCUMENTADO` (COD_PROCESO_SISTEMA_CONTROL 170772654) y `HTMLBOX_PANEL_MOTIVO_TICKETS`: se mueven a una fila nueva con `RESPONSIVE` `col-md-8` y `col-md-4` respectivamente.
  - Texto de `HTMLBOX_PANEL_IMPACTO_DOCUMENTADO`: se reemplaza el HTML del carrusel por un bloque estático con el mismo contenido (nombre de proceso, % de variación, barras Antes/Después).
- **Tools MCP para el cambio estructural**: `mover_control`/`modificar_control` para `COL_GRID_PRIORIDAD_DASHD` (RESPONSIVE), para la fila nueva que contendrá los dos paneles, y para `HTMLBOX_PANEL_IMPACTO_DOCUMENTADO`/`HTMLBOX_PANEL_MOTIVO_TICKETS` (reubicación + RESPONSIVE); `modificar_control` para el TEXTO de `HTMLBOX_PANEL_IMPACTO_DOCUMENTADO`. Edición directa del `.js` ya existente para `eventos/170771186-FORM_onLoad.js` (evento ya creado, solo se modifica su código). Protocolo de compilación (`compilar_y_previsualizar`) obligatorio después de los cambios de estructura.
- **Cambios de BD**: sin cambios de esquema. `PROC_GET_PROCESOS_DASHD` simplemente deja de invocarse desde este formulario; no se crea, altera ni borra ningún objeto de base.
- **Dependencias nuevas**: ninguna — no se agrega ni se quita ningún webservice/browser/reporte de `dependencias/dependencias.json` (el webservice que usaba `PROC_GET_PROCESOS_DASHD`, si está linkeado, queda sin uso pero no se desvincula en este change salvo pedido explícito).
