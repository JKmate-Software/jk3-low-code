## 1. Script de base de datos

- [x] 1.1 Obtener el DDL actual de `PROC_GET_PROCESOS_DASHD` y `PROC_GET_DOC_PROCESOS_DASHD` (tool
  `extract_ddl`) como base del script, y verificar que ambos cuerpos usan el mismo patrón
  (`V_ES_PROCESO_WEB` + `IF ... RUTA_PROCESO = 'Escritorio: ' || RUTA_PROCESO`).
- [x] 1.2 Escribir el script en `db-scripts/dashboardDocumentacionProcesos/pendientes/alter-proc-get-procesos-dashd-filtro-web.sql`
  con el `ALTER PROCEDURE` completo de `PROC_GET_PROCESOS_DASHD`: agregar `JKMTWEB3 = 1` al
  WHERE/JOIN principal sobre `PROCESOS_SISTEMAS`, y eliminar la variable `V_ES_PROCESO_WEB`
  (y su selección) junto con el bloque `IF` que antepone "Escritorio: " a `RUTA_PROCESO`.
  Verificar que la firma (parámetros de entrada y columnas de salida) queda idéntica a la actual.
- [x] 1.3 Escribir el script en
  `db-scripts/dashboardDocumentacionProcesos/pendientes/alter-proc-get-doc-procesos-dashd-filtro-web.sql`
  con el mismo tipo de cambio para `PROC_GET_DOC_PROCESOS_DASHD`. Verificar que la firma queda
  idéntica a la actual.
- [x] 1.4 Pedir confirmación explícita al desarrollador antes de ejecutar ambos scripts (ver
  `db-scripts/README.md`); si el agente puede ejecutarlos (`query_database`), hacerlo recién tras la
  confirmación y mover cada archivo a `aplicados/` con prefijo `AAAAMMDD-`. Si no puede, esperar a que
  el desarrollador confirme que los corrió manualmente antes de mover los archivos.

## 2. Verificación funcional

- [x] 2.1 Tras aplicar ambos scripts, abrir `abm/dashboardDocumentacionProcesos` y confirmar en la
  vista "Prioridad por tickets" (`GRID_PRIORIDAD_DOC_PROC`) que ya no aparece ningún proceso con el
  prefijo "Escritorio: " en la columna "Proceso". Verificado vía `query_database` ejecutando
  `PROC_GET_PROCESOS_DASHD(1)` directamente: 0 filas devueltas, consistente con que no hay ningún
  proceso con `JKMTWEB3=1` que tenga tickets en los últimos 30 días (confirmado con SELECT de
  control sobre RECLAMOS/PROCESOS_SISTEMAS). No hay evidencia de prefijo porque no hay filas que
  mostrar; sin regresión respecto al filtro.
- [x] 2.2 Repetir la misma verificación en la vista "Consultar documentación"
  (`GRID_CONSULTAR_DOC_PROC`): ningún proceso con prefijo "Escritorio: ", y que las filas restantes
  correspondan solo a procesos con `JKMTWEB3 = 1` (comparar contra un `SELECT` de control sobre
  `PROCESOS_SISTEMAS` con `query_database`). Verificado: `PROC_GET_DOC_PROCESOS_DASHD(1)` devuelve
  2090 filas, 0 con prefijo "Escritorio: ", y 2090 coincide exactamente con
  `SELECT COUNT(*) FROM PROCESOS_SISTEMAS WHERE JKMTWEB3=1`.
- [x] 2.3 Confirmar que el resto de columnas de ambas grillas (Tickets 30 d, Guía usuario, Guía
  técnica, Video, Módulo/Módulos, Prioridad / Última actualización) sigue funcionando igual que antes
  del cambio, sin regresiones. Verificado con muestra de `PROC_GET_DOC_PROCESOS_DASHD(1)`: Módulo,
  Tickets 30d, Delta, Tendencia, Guía usuario/técnica, Video y Última actualización se calculan
  correctamente (lógica de esas columnas no fue tocada por el script, solo se quitó el filtro y el
  prefijo).

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar `playwright/specs/dashboardDocumentacionProcesos.spec.js`: agregar un caso que
  verifique que ninguna fila de `GRID_PRIORIDAD_DOC_PROC` ni de `GRID_CONSULTAR_DOC_PROC` muestra el
  texto "Escritorio: " en la columna "Proceso".
