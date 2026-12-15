## 1. Grilla "Tickets por proceso" con data ficticia

- [x] 1.1 En `eventos/170771186-FORM_onLoad.js`, comentar (con fecha + desarrollador, no borrar) el bloque actual `WebserviceJKMT.Ejecutar('PROC_GET_PROCESOS_DASHD', { P_DUMMY: 1 }, ...)` (líneas 43-55) y reemplazarlo por un array de data ficticia con las columnas `COD_PROCESO_SISTEMA`, `NOMBRE_PROCESO`, `TICKETS_30D`, `MODULO`, `GUIA_USUARIO`, `GUIA_TECNICA`, `VIDEO`, `PRIORIDAD`, siguiendo el mismo patrón que `mockGridConsultarDocProc` (líneas 69-75 del mismo archivo). Verificar llamando `FuncionesGrillas.llenarGrilla('GRID_PRIORIDAD_DOC_PROC', <arrayMock>)` con ese array.
- [x] 1.2 Verificar en el navegador (pestaña Network) que al abrir la vista "Prioridad por tickets" la grilla se puebla sin disparar ninguna llamada a `PROC_GET_PROCESOS_DASHD`.

## 2. Ancho de la grilla a columna completa

- [x] 2.1 Con la tool MCP `modificar_control`, cambiar la propiedad `RESPONSIVE` de `COL_GRID_PRIORIDAD_DASHD` de `col-md-8` a `col-12`.
- [x] 2.2 Correr `compilar_y_previsualizar`, esperar `exitoso: true`, y verificar con una lectura fresca de `form.json`/`form.html` (buscando el ID `COL_GRID_PRIORIDAD_DASHD`) que el `RESPONSIVE` quedó en `col-12`.

## 3. Reordenar paneles "Impacto de lo documentado" y "Motivo de los tickets"

- [x] 3.1 Con las tools MCP `crear_control`/`mover_control`, crear una fila nueva debajo de `FILA_GRID_PANELES_DASHD` que contenga dos columnas: una con `RESPONSIVE col-md-8` para `HTMLBOX_PANEL_IMPACTO_DOCUMENTADO` y otra con `RESPONSIVE col-md-4` para `HTMLBOX_PANEL_MOTIVO_TICKETS`, moviendo ambos controles desde `COL_PANELES_PRIORIDAD_DASHD` a sus nuevas columnas respectivas.
- [x] 3.2 Correr `compilar_y_previsualizar`, esperar `exitoso: true`, y verificar con una lectura fresca de `form.json`/`form.html` que ambos paneles quedaron en la fila nueva con los anchos correctos.

## 4. Quitar el carrusel del panel "Impacto de lo documentado"

- [x] 4.1 Con la tool MCP `modificar_control`, reemplazar en el TEXTO de `HTMLBOX_PANEL_IMPACTO_DOCUMENTADO` (COD_PROCESO_SISTEMA_CONTROL 170772654) el HTML del carrusel (`#carousel-impacto-documentado`, `carousel-item`, `carousel-control-prev`/`carousel-control-next`, `ol.carousel-indicators`) por un bloque estático que liste los 3 procesos (Cierre de caja diario, Arqueo y rendición de cobradores, Plan de pagos de deuda) uno debajo del otro, conservando el texto de cada proceso (nombre, % de variación, barras Antes/Después).
- [x] 4.2 Correr `compilar_y_previsualizar`, esperar `exitoso: true`, y verificar con una lectura fresca de `form.html` que no queda ningún marcado `carousel-*` dentro de `HTMLBOX_PANEL_IMPACTO_DOCUMENTADO`.

## 5. Verificación funcional de la vista completa

- [x] 5.1 Verificación manual (con captura o descripción explícita de lo visto, confirmada por el desarrollador): abrir la vista "Prioridad por tickets" y confirmar que la grilla ocupa el ancho completo, que debajo aparecen los dos paneles lado a lado (col-md-8/col-md-4), que "Impacto de lo documentado" no tiene flechas ni indicadores ni hace slide, y que el resto del formulario (vista "Consultar documentación", selector de vistas, stat cards) sigue funcionando igual que antes.

## 6. Testing automatizado (Playwright)

- [x] 6.1 En `playwright/specs/dashboardDocumentacionProcesos.spec.js` (crear si no existe), agregar un caso que abra la vista "Prioridad por tickets" y verifique: la grilla "Tickets por proceso" se puebla con filas sin que se dispare ninguna request de red a `PROC_GET_PROCESOS_DASHD`, la columna contenedora de la grilla tiene ancho completo, y los paneles "Impacto de lo documentado"/"Motivo de los tickets" aparecen lado a lado debajo de la grilla sin controles de carrusel (`.carousel-control-prev`, `.carousel-control-next`, `.carousel-indicators`) en el DOM.

## 7. Ajustes adicionales de UI (pedidos durante la implementación, no en el alcance original)

- [x] 7.1 Panel "Impacto de lo documentado" (`HTMLBOX_PANEL_IMPACTO_DOCUMENTADO`): los 3 procesos de ejemplo pasan de apilados verticalmente a una misma fila, lado a lado (sin wrap), usando `d-flex` + `flex:1 1 0` por item. Spec `mock-vista-prioridad-tickets` actualizado ("uno debajo del otro" → "en una misma fila, lado a lado").
- [x] 7.2 Columnas "Guía usuario"/"Guía técnica"/"Video" en ambas grillas (`GRID_PRIORIDAD_DOC_PROC` y `GRID_CONSULTAR_DOC_PROC`): badges con fondo de color reemplazados por texto coloreado sin fondo (`text-success`/`text-warning`/`text-danger`), mismo patrón de reuso de clases Bootstrap que `ESTILOS_PRIORIDAD` en `Plantillas/Portal de Tickets/plantilla.js`. El badge de la columna "Prioridad" queda sin tocar (pedido explícito del desarrollador). Specs `grilla-prioridad-tickets` y `mock-vista-consultar-documentacion` actualizados.
- [x] 7.3 Espaciado entre stat cards y grilla en "Prioridad por tickets": se eliminó el DIV wrapper extra `WRAP_STATS_PRIORIDAD_DASHD` (duplicaba el `margin-bottom` forzado por `!important` en `plantilla.css`) y se movió `HTMLBOX_STATS_PRIORIDAD_TICKETS` directo como hijo de `VISTA_PRIORIDAD_TICKETS`, igual que en "Consultar documentación". Sin requirement de spec dedicado (ajuste de consistencia visual, sin comportamiento nuevo).
- [x] 7.4 Subtítulo del panel "Impacto de lo documentado" ("tickets en los 30 dias..."): se agregó la clase `fw-normal`.
- [x] 7.5 Playwright (`dashboardDocumentacionProcesos.spec.js`) actualizado para reflejar 7.1 y 7.2: aserciones de badges de documentación reemplazadas por texto coloreado, y nueva verificación de que los 3 procesos del panel "Impacto de lo documentado" quedan en la misma fila (misma coordenada Y). No ejecutado todavía (pendiente de confirmación para correr la suite).
