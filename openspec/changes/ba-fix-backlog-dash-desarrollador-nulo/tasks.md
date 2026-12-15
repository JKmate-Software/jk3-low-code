## 1. Rollback y script de BD

- [ ] 1.1 Confirmar que `db-scripts/dashboard_detallex_desarrollador/rollback/proc_get_backlog_dash_x_des-rollback.sql`
  contiene el DDL completo y actual de `PROC_GET_BACKLOG_DASH_X_DES` (ya extraído con `extract_ddl`
  antes de este change) y verificar que coincide con una lectura fresca de `extract_ddl` sobre
  `PROC_GET_BACKLOG_DASH_X_DES` en DESARROLLO.
- [ ] 1.2 Confirmar que `db-scripts/dashboard_detallex_desarrollador/pendientes/proc_get_backlog_dash_x_des-fix-cod-desarrollador.sql`
  tiene el `CREATE OR ALTER` completo con el único cambio necesario (`WHERE A.COD_DESARROLLADOR =
  :P_COD_DESARROLLADOR` en lugar de `A.COD_DESARROLLADOR_RESP`), sin otra modificación al cuerpo del
  procedure.

## 2. Aplicar el script (con confirmación del programador)

- [ ] 2.1 Mostrarle al desarrollador el contenido de
  `pendientes/proc_get_backlog_dash_x_des-fix-cod-desarrollador.sql` y pedir el ok explícito antes de
  aplicarlo en DESARROLLO (regla de "Seguridad de datos" de `CLAUDE.md`).
- [ ] 2.2 Con el ok, aplicar el script en DESARROLLO (`firebird-desarrollo` si está conectado,
  marcando la sentencia con el parámetro `change`; si no, que lo aplique el desarrollador a mano) y
  mover el script a `aplicados/AAAAMMDD-proc_get_backlog_dash_x_des-fix-cod-desarrollador.sql` con su
  encabezado de trazabilidad, solo tras confirmar la ejecución.

## 3. Verificar el webservice y el formulario

- [ ] 3.1 Verificar que el webservice (`COD_METODO_WEBSERVICE` 17077109, SSQL `SELECT * FROM
  PROC_GET_BACKLOG_DASH_X_DES(@P_COD_DESARROLLADOR)`) sigue funcionando sin cambios: como el
  procedure no cambia de firma, no se espera tener que tocar `modificar_webservice`; confirmarlo
  invocando el webservice (o revisando `dependencias/dependencias.json` del formulario) y comprobando
  que devuelve las mismas columnas (`RESULTADO`, `MENSAJE_ERROR`, `PENDIENTE_POR_INICIAR`,
  `INICIADO`, `REABIERTA`, `EN_CURSO`, `TOTAL_TAREAS`).
- [ ] 3.2 Sin cambios de estructura de formulario en este change (no aplica `crear_control` ni
  `compilar_y_previsualizar`): confirmar que no hace falta tocar
  `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/` más allá de lo ya cubierto en 3.1.

## 4. Validar el conteo corregido

- [ ] 4.1 Con `query_database` (SELECT de solo lectura), para al menos un desarrollador con
  asignaciones activas con `COD_DESARROLLADOR_RESP IS NULL` y `COD_DESARROLLADOR` seteado, comparar
  el resultado de `PROC_GET_BACKLOG_DASH_X_DES` antes/después contra un `SELECT COUNT(*)` manual
  sobre `ASIGNACION_JK3` filtrando por `COD_DESARROLLADOR` y verificar que coincide con
  `TOTAL_TAREAS` (sumando `EN_CURSO`).
- [ ] 4.2 Confirmar que el resultado de `PROC_GET_BACKLOG_DASH_X_DES` para ese mismo desarrollador
  coincide en cantidad de asignaciones activas con lo que devuelve
  `GET_ASIGNACION_DESARROLLADORES`/`GET_ACTUAL_HORARIOS_DES` para el mismo `COD_DESARROLLADOR`
  (criterio de aceptación de la tarea #7224).

## 5. Testing

- [ ] 5.1 Verificación manual: el formulario `abm/dashboardDetallexDesarrollador` no está en
  `playwright/formularios.json` (no hay cobertura del ritual smoke genérico para este proceso) y el
  cambio es 100% de BD (sin tocar controles ni JS), por lo que no aplica Playwright ni Testing con
  Claude in Chrome para este change — la verificación es la de la sección 4 (SQL) más, si el
  desarrollador lo pide, abrir el panel "Sus tareas del backlog" en el formulario real y confirmar
  visualmente que el texto auxiliar y las 3 stat-cards muestran los valores corregidos para un
  desarrollador con asignaciones `COD_DESARROLLADOR_RESP` nulo.
