## 1. Base de datos

- [x] 1.1 Escribir el script `CREATE OR ALTER PROCEDURE GET_ASIGNACION_DESARROLLADORES` en
  `db-scripts/misTareas/pendientes/agregar-color-perfil-jk-resp.sql`, agregando `DR.COLOR_PERFIL_JK
  AS COLOR_PERFIL_JK_RESP` al `SELECT` interno, `COLOR_PERFIL_JK_RESP VARCHAR(7)` al `RETURNS` y
  `:COLOR_PERFIL_JK_RESP` al `INTO`, sin tocar ningún otro campo existente (ver design.md -
  Decisión 1). No ejecutar contra la base: esperar confirmación explícita del desarrollador: si el
  agente puede ejecutarlo vía `query_database`, lo hace recién tras esa confirmación y mueve el
  archivo a `db-scripts/misTareas/aplicados/<AAAAMMDD>-agregar-color-perfil-jk-resp.sql`; si no
  puede, pide al desarrollador que lo corra manualmente y mueve el archivo recién cuando este
  confirme que lo aplicó.
- [x] 1.2 Verificar el cambio corriendo `SELECT COLOR_PERFIL_JK_RESP FROM
  GET_ASIGNACION_DESARROLLADORES(...)` con un `IN_COD_ASIGNACION_JK3` de una tarea con responsable
  asignado y confirmar que trae el color de perfil del desarrollador responsable (no `NULL`).

## 2. Estructura de GRID_TAREAS_COLUMNA

- [x] 2.1 Agregar la columna `RESPONSABLE` (`TITULO`: "Responsable") a `GRID_TAREAS_COLUMNA` con la
  tool MCP `agregar_columna_grilla`, posicionada entre `AVANCE_HORAS` (POSICION 4) y `EMPRESA`
  (POSICION 5 actual).
- [x] 2.2 Agregar la columna `DESARROLLADOR` (`TITULO`: "Desarrollador") a `GRID_TAREAS_COLUMNA` con
  `agregar_columna_grilla`, inmediatamente después de `RESPONSABLE`.
- [x] 2.3 Reacomodar `POSICION`/`ORDEN` de `EMPRESA`, `FECHA_COMPROMISO` y `BTN_VER` con
  `modificar_columna_grilla` para que queden después de `DESARROLLADOR`, en el mismo orden relativo
  que tenían entre sí.
- [x] 2.4 Ejecutar `compilar_y_previsualizar` y verificar en una lectura fresca de `form.json` que
  `GRID_TAREAS_COLUMNA` lista las 9 columnas en el orden: Tarea, Nombre, Prioridad, Avance y horas,
  Responsable, Desarrollador, Empresa, Compromiso, Ver detalle.

## 3. Lógica JS

- [x] 3.1 En `abrirModalTareasColumna()` (`eventos/170421183-FORM_SCRIPTS.js`), agregar al objeto de
  fila la clave `RESPONSABLE` con el avatar circular (iniciales vía `getIniciales(tarea
  .DESARROLLADOR_RESP)`, color de fondo `tarea.COLOR_PERFIL_JK_RESP`) + el nombre del responsable a
  la derecha, mismo markup que el avatar ya usado en `construirTarea`/el panel de tickets
  relacionados (ver design.md - Decisión 2).
- [x] 3.2 En el mismo mapeo, agregar la clave `DESARROLLADOR` con el avatar de `tarea
  .DESARROLLADOR_ACTUAL`/`tarea.COLOR_PERFIL_JK_ACTUAL` solo cuando `_usuario.ES_ADMIN === 1 &&
  codDesarrolladorFiltro === undefined`; en caso contrario, cadena vacía.
- [x] 3.3 Calcular `mostrarColDesarrollador` con la misma condición del punto 3.2 y aplicar
  `$('#modal-tareas-columna').toggleClass('oculta-col-desarrollador', !mostrarColDesarrollador)`
  antes de poblar la grilla, para ocultar también el header (ver design.md - Decisión 3).
- [x] 3.4 Agregar en el bloque `CSS_AJUSTES_MISTAREAS` (`modificar_control` sobre
  `CSS_AJUSTES_MISTAREAS`) la regla `nth-child` que oculte header + celdas de la columna
  "Desarrollador" cuando el modal tiene la clase `.oculta-col-desarrollador`, con un comentario que
  referencie este change (misma convención que el comentario ya existente sobre `nth-child(2)` en
  ese bloque).
- [x] 3.5 Compilar con `compilar_y_previsualizar` y verificar en `form.html`/`form.json` que los
  controles/eventos tocados quedaron persistidos.

## 4. Verificación funcional

- [x] 4.1 Verificación manual: con un usuario admin y el tablero sin filtro de desarrollador, abrir
  `modal-tareas-columna` de una columna con tareas y confirmar que aparecen Responsable y
  Desarrollador con avatar + nombre, en el orden correcto. Requiere confirmación del desarrollador
  (captura o descripción explícita de lo visto).
- [x] 4.2 Verificación manual: con el mismo usuario admin pero con el tablero filtrado a un
  desarrollador puntual, confirmar que la columna Desarrollador no se muestra (ni su header) y que
  Responsable sigue visible.
- [x] 4.3 Verificación manual: con un usuario no-admin, confirmar que la columna Desarrollador no se
  muestra y que Responsable sigue visible.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar `playwright/specs/misTareas.spec.js` (crear si no existe un spec para este
  formulario) agregando un caso que, logueado como admin sin filtro de desarrollador, abra
  `modal-tareas-columna` de una columna con tareas y verifique que `GRID_TAREAS_COLUMNA` renderiza
  las columnas "Responsable" y "Desarrollador" con el texto del nombre correspondiente.
- [x] 5.2 Agregar un caso que, logueado como admin con el tablero filtrado a un desarrollador
  puntual, verifique que la columna "Desarrollador" no está presente en `GRID_TAREAS_COLUMNA` (ni su
  header).
