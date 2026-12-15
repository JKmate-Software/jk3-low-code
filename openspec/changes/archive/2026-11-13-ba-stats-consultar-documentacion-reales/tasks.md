## 1. Base de datos

- [x] 1.1 Escribir el script del stored procedure `PROC_GET_STATS_CONSULTA_DASHD` (sin parámetros de
  entrada; retorna `RESULTADO`/`MENSAJE_ERROR` + los 8 valores: `TOTAL_PROCESOS_CON_ARTICULO`,
  `GUIA_USUARIO_PUB`, `PCT_GUIA_USUARIO_PUB`, `GUIA_TECNICA_PUB`, `PCT_GUIA_TECNICA_PUB`,
  `CON_VIDEO_PUB`, `PCT_CON_VIDEO_PUB`, `SIN_DOCUMENTACION`) en
  `db-scripts/dashboardDocumentacionProcesos/pendientes/PROC_GET_STATS_CONSULTA_DASHD.sql`, siguiendo
  los criterios de `design.md` (denominador único `COUNT(DISTINCT COD_PROCESO_SISTEMA)` sobre
  `ARTICULOS_HELPDESK`, criterio de "con video" igual al ya usado en `PROC_GET_PROCESOS_DASHD`) y
  verificar que el archivo quedó creado en esa ruta.
- [x] 1.2 Pedir confirmación explícita al desarrollador antes de ejecutar el script; una vez
  confirmado (o ejecutado por el desarrollador y confirmado como aplicado), correrlo vía
  `query_database`/herramienta equivalente y mover el archivo a
  `db-scripts/dashboardDocumentacionProcesos/aplicados/AAAAMMDD-PROC_GET_STATS_CONSULTA_DASHD.sql`.
- [x] 1.3 Verificar el procedure creado con `extract_ddl` (`type: procedure`,
  `name: PROC_GET_STATS_CONSULTA_DASHD`) y confirmar que el DDL en base coincide con el script
  aplicado.

## 2. Webservice

- [x] 2.1 Dar de alta el webservice desde el procedure con la tool MCP
  `crear_webservice_desde_procedure` (`nombreProcedure: PROC_GET_STATS_CONSULTA_DASHD`), que linkea
  el webservice al formulario `170771186-dashboardDocumentacionProcesos` en la misma llamada, y
  confirmar en la respuesta si fue creado o reutilizado (`reutilizado: true/false`).
- [x] 2.2 Mostrar al desarrollador una tabla con el webservice nuevo y pedir confirmación explícita
  antes de agregarlo a `dependencias/dependencias.json`; una vez confirmado, agregarlo.

## 3. Estructura del formulario

- [x] 3.1 Modificar el control `HTMLBOX_STATS_CONSULTAR_DOC` (`COD_PROCESO_SISTEMA_CONTROL`
  170772656) con la tool MCP `modificar_control`, agregando los `id` propios a cada valor/subtítulo
  de las 4 stat cards: `STAT_CONSULTA_GUIA_USUARIO_VALOR`/`_SUB`,
  `STAT_CONSULTA_GUIA_TECNICA_VALOR`/`_SUB`, `STAT_CONSULTA_VIDEO_VALOR`/`_SUB`,
  `STAT_CONSULTA_SIN_DOC_VALOR`/`_SUB`, sin tocar el resto del markup/estilo existente.
- [x] 3.2 Correr `compilar_y_previsualizar` y esperar `exitoso: true`.
- [x] 3.3 Releer en frío `form.html` buscando el `ID` `HTMLBOX_STATS_CONSULTAR_DOC` puntual (no
  listar el árbol completo) y verificar que los 6 spans con los `id` del paso 3.1 están presentes.

## 4. JavaScript de eventos

- [x] 4.1 Agregar la función `cargarStatsConsultarDocumentacion()` en
  `eventos/170771186-FORM_onLoad.js`, que llama a
  `WebserviceJKMT.Ejecutar('PROC_GET_STATS_CONSULTA_DASHD', ...)` sin parámetros y pinta los 4
  valores + subtextos en los spans creados en 3.1, siguiendo el mismo patrón (incluido manejo de
  error con `BSAlert`) que `cargarStatsPrioridadTickets()`.
- [x] 4.2 Agregar la llamada a `cargarStatsConsultarDocumentacion()` en el arranque de `FORM_onLoad`,
  junto a la llamada existente a `cargarStatsPrioridadTickets()` (sin esperar a que la vista
  "Consultar documentación" esté visible).
- [x] 4.3 Correr `compilar_y_previsualizar` tras este cambio (edición de evento ya existente) y
  esperar `exitoso: true` antes de dar la tarea por terminada.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar `playwright/specs/dashboardDocumentacionProcesos.spec.js` (crearlo si no existe
  aún para este formulario) agregando un caso que entra a la vista "Consultar documentación" y
  verifica que las 4 stat cards (`#STAT_CONSULTA_GUIA_USUARIO_VALOR`,
  `#STAT_CONSULTA_GUIA_TECNICA_VALOR`, `#STAT_CONSULTA_VIDEO_VALOR`, `#STAT_CONSULTA_SIN_DOC_VALOR`)
  muestran un valor numérico (no el placeholder mock "28 / 64" ni vacío).
- [ ] 5.2 (pendiente -- sin fixture disponible aún, ver nota abajo) Agregar un caso que verifica que, tras publicar o despublicar la versión de un artículo
  existente (vía fixture/preparación de datos de prueba) y recargar la vista, el valor de la stat
  card correspondiente cambia -- confirmando el criterio de aceptación de "reflejar el cambio al
  recargar".

## 6. Verificación manual

- [x] 6.1 Pedir al desarrollador que confirme visualmente (captura o descripción explícita) que las
  4 stat cards de "Consultar documentación" muestran valores reales y coherentes con los datos
  actuales de `ARTICULOS_HELPDESK`/`ARTICULOS_HELPDESK_VERSIONES`, antes de dar el change por
  terminado.
