## 1. Base de datos

- [x] 1.1 Escribir el script `ALTER PROCEDURE PROC_GET_STATS_CONSULTA_DASHD` en
      `db-scripts/dashboardDocumentacionProcesos/pendientes/alter-proc-get-stats-consulta-dashd.sql`
      (no ejecutar directo) con la nueva lógica: `TOTAL_PROCESOS_SISTEMA` (renombrado desde
      `TOTAL_PROCESOS_CON_ARTICULO`) como `SELECT COUNT(*) FROM PROCESOS_SISTEMAS WHERE JKMTWEB3=1`;
      `GUIA_USUARIO_PUB`, `GUIA_TECNICA_PUB`, `CON_VIDEO_PUB` y sus `PCT_*` recalculados sobre ese
      universo `JKMTWEB3=1` reutilizando el criterio `EXISTS`/`ESTADO='Publicado'` de
      `PROC_GET_PROCESOS_DASHD`/`PROC_GET_DOC_PROCESOS_DASHD`; `SIN_DOCUMENTACION` como el resto.
      Mantener el contrato `RESULTADO`/`MENSAJE_ERROR` ya existente del SP (es invocado directo por
      `WebserviceJKMT.Ejecutar`). Verificar contando manualmente contra `PROCESOS_SISTEMAS` que la
      suma de criterios es internamente consistente con el nuevo denominador (2090).
      Nota: `GRID_CONSULTAR_DOC_PROC`/`PROC_GET_DOC_PROCESOS_DASHD` queda fuera de alcance -- sigue
      sin filtrar por `JKMTWEB3` (se resuelve en otra tarea), por lo que el denominador de las stat
      cards (2090) no va a coincidir con el total de la grilla (5058) hasta que esa otra tarea se
      implemente.
- [x] 1.2 Pedir confirmación explícita al desarrollador antes de ejecutar el script; tras la
      confirmación, aplicarlo con `query_database`/herramienta de BD disponible y mover el archivo a
      `db-scripts/dashboardDocumentacionProcesos/aplicados/<AAAAMMDD>-alter-proc-get-stats-consulta-dashd.sql`.

## 2. Evento del formulario

- [x] 2.1 Editar `eventos/170771186-FORM_onLoad.js` (función `cargarStatsConsultarDocumentacion`)
      para leer `TOTAL_PROCESOS_SISTEMA` en lugar de `TOTAL_PROCESOS_CON_ARTICULO` del resultado de
      `WebserviceJKMT.Ejecutar('PROC_GET_STATS_CONSULTA_DASHD', ...)`, sin cambiar ninguna otra
      lógica de la función.
- [x] 2.2 Correr `compilar_y_previsualizar` sobre `dashboardDocumentacionProcesos` y, tras una
      respuesta `exitoso: true`, releer en frío (buscar el ID puntual, no listar el árbol completo)
      `form.json`/`form.html` para confirmar que el cambio de evento quedó persistido.

## 3. Verificación

- [x] 3.1 Verificación manual: abrir la vista "Consultar documentación" del dashboard con el SP ya
      aplicado y confirmar que el denominador mostrado en las 4 stat cards coincide con la cantidad
      de procesos `JKMTWEB3=1` en `PROCESOS_SISTEMAS` (2090 -- NO con el total de la grilla
      `GRID_CONSULTAR_DOC_PROC`, que de momento sigue sin ese filtro y queda en 5058), y que los
      porcentajes de cada card son coherentes con ese denominador. Requiere confirmación del
      desarrollador (captura o descripción explícita de lo visto), ya que depende del estado real de
      `PROCESOS_SISTEMAS`/`ARTICULOS_HELPDESK` en la instancia.
