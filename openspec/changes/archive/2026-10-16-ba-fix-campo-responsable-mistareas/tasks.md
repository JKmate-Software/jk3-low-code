## 1. Base de datos (pendiente de confirmación del desarrollador)

- [x] 1.1 Escribir el script `CREATE OR ALTER PROCEDURE GET_ASIGNACION_DESARROLLADORES` en
  `db-scripts/misTareas/pendientes/renombrar-nombre-pespondable-a-desarrollador-resp.sql`,
  renombrando el campo de salida `NOMBRE_PESPONDABLE` a `DESARROLLADOR_RESP` en `RETURNS`, en el
  `SELECT` del cursor interno (`DR.NOMBRE AS DESARROLLADOR_RESP`) y en la lista `INTO`, sin tocar
  ninguna otra columna ni la lógica de filtrado/joins existente -- no ejecutar directo contra la
  base.
- [x] 1.2 Mostrar el script al desarrollador como texto y esperar su confirmación explícita antes de
  ejecutarlo contra la base.
- [x] 1.3 Una vez confirmado, ejecutar el script (`query_database` si el agente puede, o esperar que
  el desarrollador confirme haberlo corrido manualmente) y mover el archivo a
  `db-scripts/misTareas/aplicados/` con prefijo `AAAAMMDD-`.

## 2. Formulario `abm/misTareas` -- detalle y modal de tarea

- [x] 2.1 En `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`, función
  `pintarDetalleTarea`, cambiar `$('#responsable-ticket').text(tarea.DESARROLLADOR_ACTUAL || '-')`
  por `$('#responsable-ticket').text(tarea.DESARROLLADOR_RESP || '-')` y verificar que no quede
  ninguna otra referencia a `NOMBRE_PESPONDABLE`/`DESARROLLADOR_ACTUAL` mal usada como "responsable"
  en el mismo archivo (buscar todas las ocurrencias de `PESPONDABLE` antes de dar la tarea por
  terminada).
- [x] 2.2 En el mismo archivo, función que precarga el modal de editar (líneas ~509-510), cambiar
  `$("#selDesResAEA").val(tarea.COD_DESARROLLADOR_ACTUAL)` por
  `$("#selDesResAEA").val(tarea.COD_DESARROLLADOR_RESP)` y
  `$("#selDesResAEA_JKSEARCH").val(tarea.DESARROLLADOR_ACTUAL)` por
  `$("#selDesResAEA_JKSEARCH").val(tarea.DESARROLLADOR_RESP)` -- el select "Responsable *" del modal
  hoy precarga el desarrollador actual, no el responsable real (mismo bug que el detalle).
- [x] 2.3 Si el formulario tiene un webservice/parámetro registrado con el nombre viejo del campo
  (`consultar_webservice_por_nombre GET_ASIGNACION_DESARROLLADORES` para confirmar), actualizarlo
  con `modificar_parametro_webservice` para reflejar `DESARROLLADOR_RESP`. -- Verificado: el
  webservice (`COD_METODO_WEBSERVICE 1600140`) es `SELECT * FROM GET_ASIGNACION_DESARROLLADORES(...)`,
  sin parámetros de salida registrados (solo los 11 de entrada vía `@...`); no requiere cambio.
- [x] 2.4 Compilar con `compilar_y_previsualizar` y verificar en frío (releer `form.json`/
  `form.html` buscando el control puntual) que el detalle y el modal muestran el responsable
  correcto.

## 3. Formulario `abm/control_horarios_desarrolladores` -- consumidor existente del mismo webservice

- [x] 3.1 En `JK3-ADA/Forms/1600113926-control_horarios_desarrolladores/eventos/1600113926-FORM_SCRIPTS.js:597`,
  cambiar `ItemEditar.NOMBRE_PESPONDABLE` por `ItemEditar.DESARROLLADOR_RESP` en la llamada a
  `JKSelectInstances["cboDesarrolladorResEA"].selectItem(...)`.
- [x] 3.2 Compilar con `compilar_y_previsualizar` y verificar en frío que `cboDesarrolladorResEA`
  sigue precargando correctamente el responsable al editar un registro existente.

## 4. Verificación de consistencia del filtro de responsable (sin cambios de código esperados)

- [x] 4.1 Confirmar en vivo (admin, `CONTROL_FORM_17042369` con un `codDesarrolladorRespFiltro`
  seteado) que el Kanban principal (todas las columnas) y el panel "En curso" muestran el mismo
  subconjunto de tareas para ese filtro. Si se detecta alguna columna del Kanban principal que no
  respete `COD_DESARROLLADOR_RESP`, corregirla en JS cruzando contra la respuesta ya filtrada de
  `GET_ASIGNACION_DESARROLLADORES` (mismo patrón que `panel-en-curso-filtro-responsable`), sin
  modificar el SP si no hace falta. -- Confirmado por el desarrollador (2026-10-15): coinciden, sin
  inconsistencia de filtrado.
- [x] 4.2 Confirmar que `abm/detalleTicketInterno` sigue funcionando sin cambios (no lee
  `NOMBRE_PESPONDABLE`/`DESARROLLADOR_RESP`, solo `COD_DESARROLLADOR_RESP`). -- Verificado por código:
  solo dos eventos leen `COD_DESARROLLADOR_RESP` (el código), ninguno lee el campo de nombre.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar/crear `playwright/specs/mistareas.spec.js`: caso que abre el detalle de una
  tarea cuyo `COD_DESARROLLADOR_RESP` difiere del desarrollador actual y verifica que
  `#responsable-ticket` muestra el nombre del responsable, no el del desarrollador actual. --
  Corregido el test invertido existente (tarea #6166, RESP 100132 != actual 100012) y separado el
  caso del avatar de card (regresión, fuera de alcance, sigue usando DESARROLLADOR_ACTUAL).
- [x] 5.2 Caso que abre el modal de edición de esa misma tarea y verifica que `selDesResAEA` queda
  preseleccionado en el mismo responsable que el detalle. -- Cubierto en el mismo test que 5.1.
- [x] 5.3 Caso (admin) que aplica el filtro "Desarrollador responsable" y verifica que el Kanban
  principal y el panel "En curso" muestran el mismo conjunto de tareas. -- Agregado caso nuevo contra
  datos reales para el Kanban principal (todas las columnas); el panel "En curso" ya tenía cobertura
  equivalente (`panel-en-curso-filtro-responsable`).

## 6. Verificación manual

- [x] 6.1 Confirmación del desarrollador (captura o descripción explícita) de que, tras aplicar el
  script de BD, el detalle/modal de `misTareas` y el combo de `control_horarios_desarrolladores`
  muestran el responsable correcto en una tarea real con `COD_DESARROLLADOR_RESP` distinto del
  desarrollador actual. -- Confirmado explícitamente por el desarrollador (2026-10-16).
