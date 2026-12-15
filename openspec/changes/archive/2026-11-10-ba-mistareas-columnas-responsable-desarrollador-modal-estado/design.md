## Context

`GRID_TAREAS_COLUMNA` es una grilla DataTables poblada vía `FuncionesGrillas.llenarGrillaConPost`
desde `abrirModalTareasColumna()` (`eventos/170421183-FORM_SCRIPTS.js:1748`), a partir de objetos
`tarea` que ya trae en memoria `window.tareasMap`/`window.kanbanPaginacion` (poblados por
`GET_ASIGNACION_DESARROLLADORES` en `FORM_ONLOAD`). No hay una llamada a BD nueva para esta modal:
todo el dato de responsable/desarrollador que se agregue tiene que venir ya incluido en esos
objetos `tarea`.

El objeto `tarea` actual trae `DESARROLLADOR_RESP` (nombre del responsable) pero **no** un color de
perfil asociado -- `GET_ASIGNACION_DESARROLLADORES` solo expone `COLOR_PERFIL_JK_ACTUAL` (color del
desarrollador actual, vía `DA.COLOR_PERFIL_JK`), no el color del responsable (`DR` ya está joineado
en el SP por `COD_DESARROLLADOR_RESP`, pero no se selecciona su color). Ver proposal.md - Impact.

El patrón de avatar (iniciales + color de perfil) ya está estandarizado en el formulario:
`getIniciales(nombre)` + `<div class="rounded-circle ...">` con `background-color` tomado de un
campo `COLOR_PERFIL_JK*`. Dos usos ya existentes sirven de referencia directa:
- Card del tablero (`construirTarea`, línea ~796): avatar de `DESARROLLADOR_ACTUAL` +
  `COLOR_PERFIL_JK_ACTUAL`, visible solo si `_usuario.ES_ADMIN === 1 && codDesarrolladorFiltro ===
  undefined`. Esta es la condición exacta pedida para la columna "Desarrollador" de esta modal --
  no el patrón de `GRID_ARCHIVADOS`/`columna-desarrollador-archivados` (que oculta por admin
  solamente, sin considerar el filtro). La tarea describe ambos como "el mismo patrón", pero el
  código real que combina admin + filtro vive en `construirTarea`, no en `GRID_ARCHIVADOS`; se usa
  ese como referencia porque es el que coincide con el criterio de aceptación pedido.
- Panel de tickets relacionados (línea ~494): avatar de `RESPONSABLE` + `COLOR_PERFIL_JK`, aunque
  sobre un dataset distinto (no `GET_ASIGNACION_DESARROLLADORES`).

## Goals / Non-Goals

**Goals:**
- Agregar las columnas Responsable/Desarrollador a `GRID_TAREAS_COLUMNA` reutilizando el mismo
  helper `getIniciales()` y el mismo markup de avatar ya usado en el resto del formulario.
- Resolver el color de perfil faltante del Responsable agregando un único campo de salida al SP
  existente, sin tocar ningún otro campo.

**Non-Goals:**
- No se modifica `GRID_ARCHIVADOS` ni su columna Desarrollador existente.
- No se agrega ordenamiento/filtro por Responsable o Desarrollador en esta grilla.
- No se cambia qué tareas trae `GET_ASIGNACION_DESARROLLADORES` ni sus parámetros de entrada.

## Decisions

### 1. Agregar `COLOR_PERFIL_JK_RESP` al SP en vez de resolver el color en JS
`DR` (alias de `DESARROLLADORES` por `COD_DESARROLLADOR_RESP`) ya está joineado en el SP
(`GET_ASIGNACION_DESARROLLADORES.md`, línea 226) para resolver `DESARROLLADOR_RESP` -- agregar
`DR.COLOR_PERFIL_JK AS COLOR_PERFIL_JK_RESP` al `SELECT`/`RETURNS`/`INTO` es una sola línea extra
en tres lugares, sin joins nuevos. Alternativa descartada: resolver el color en JS con otra
consulta (ej. `BrowsersJKMT`/webservice aparte) -- more rondtrips, sin necesidad, cuando el dato ya
está en el mismo join. Esto es DDL sobre un SP existente, va a
`db-scripts/misTareas/pendientes/` como script de `CREATE OR ALTER PROCEDURE` (ver tasks.md) y
requiere confirmación explícita del desarrollador antes de ejecutarse.

### 2. Insertar los campos en el mapeo de `filas` dentro de `abrirModalTareasColumna()`
Mismo lugar donde ya se arma `AVANCE_HORAS`/`EMPRESA`/etc. (línea ~1779): agregar `RESPONSABLE` y
`DESARROLLADOR` como nuevas claves del objeto de fila, con el HTML del avatar ya armado ahí mismo
(mismo criterio que `PRIORIDAD`/`AVANCE_HORAS`, que también entregan HTML pre-renderizado a la
grilla). `DESARROLLADOR` se arma condicionalmente: si `_usuario.ES_ADMIN === 1 &&
codDesarrolladorFiltro === undefined` se arma el HTML del avatar; si no, se asigna cadena vacía
(la columna existe en la grilla pero queda vacía -- ver Decisión 3 para por qué no se oculta la
columna entera).

### 3. Visibilidad de la columna "Desarrollador": ocultar la columna completa (header + celdas) vía
clase CSS en el contenedor de la modal, no solo vaciar las celdas
Vaciar el contenido de la celda (Decisión 2) no alcanza para cumplir "la columna SHALL NOT
mostrarse" -- el header "Desarrollador" seguiría visible. Como la grilla no usa la API de
DataTables `columns().visible()` en ningún otro lugar de este formulario (se arma 100% vía
`llenarGrillaConPost` con columnas fijas definidas en `form.json`), se evita introducir esa API acá
en solitario. En su lugar: agregar una clase al contenedor del modal
(`$('#modal-tareas-columna').toggleClass('oculta-col-desarrollador', !mostrarColDesarrollador)`,
calculado con la misma condición de la Decisión 2) y una regla CSS en
`CSS_AJUSTES_MISTAREAS` que oculte, por posición de columna (`nth-child`), el `th`/`td`
correspondiente cuando esa clase está presente -- mismo mecanismo que ya usa este formulario para
estilos condicionales de grilla (ver `.dataTables_wrapper` y reglas de `#GRID_TAREAS_COLUMNA` ya
existentes en ese mismo bloque CSS). Alternativa descartada: usar `columns().visible()` de
DataTables -- viable, pero es un mecanismo nuevo para este formulario que obliga a re-dibujar la
tabla cada vez que cambia el filtro de desarrollador, agregando complejidad sin beneficio real
frente al toggle de clase CSS.

### 4. Orden final de columnas en `GRID_TAREAS_COLUMNA`
`agregar_columna_grilla` para `RESPONSABLE` con `POSICION`/`ORDEN` entre `AVANCE_HORAS` (actual
POSICION 4) y `EMPRESA` (actual POSICION 5), y para `DESARROLLADOR` inmediatamente después. Las
columnas existentes `EMPRESA`, `FECHA_COMPROMISO` y `BTN_VER` corren su `POSICION`/`ORDEN` dos
lugares hacia atrás -- usar `modificar_columna_grilla` sobre esas tres después de crear las dos
nuevas (ver skill `add_column.md` del formulario para la mecánica exacta de reordenamiento).

## Risks / Trade-offs

- [Alterar `GET_ASIGNACION_DESARROLLADORES` reinicia el plan de ejecución cacheado del SP en
  producción al primer uso tras el alter] → Riesgo operativo bajo y ya asumido rutinariamente para
  cualquier `ALTER PROCEDURE`; no requiere mitigación adicional más allá de aplicar el script en
  horario de bajo uso si el desarrollador lo prefiere (decisión suya al confirmar el script).
- [Ocultar la columna por CSS `nth-child` es frágil si en el futuro se reordenan columnas de
  `GRID_TAREAS_COLUMNA` sin actualizar el selector] → Documentar el `nth-child` usado con un
  comentario que referencie este change, igual que ya se documentó el `nth-child(2)` existente para
  la celda `COD_ASIGNACION_JK3` en el mismo bloque CSS.
