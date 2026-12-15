## 1. Indicador redondo y botón "ver" en el header de cada columna

- [x] 1.1 Con `modificar_control` sobre `CONTROL_FORM_17042365` (propiedad `TEXTO`), por cada una
  de las 6 columnas (`POR INICIAR`, `INICIADA`, `REABIERTO`, `EN_CURSO`, `FINALIZA DESARROLLO`,
  `FINALIZADA`) reemplazar `<span class="badge badge-count">0</span>` por
  `<span class="badge-count badge-count-circular">0</span>`, preservando el resto del
  `card-header` tal cual (incluido el botón de pausa propio de `EN_CURSO`). Verificar comparando el
  `TEXTO` antes/después por columna, sin que falte ninguna de las 6.
- [x] 1.2 En el mismo `modificar_control`, agregar a cada `card-header` un botón
  `<button type="button" class="btn-ver-columna" data-status="ESTADO"><div class="icon-eye">
  </div></button>` (con el `ESTADO` real de esa columna, igual al `data-status` del `.col`
  contenedor). Verificar que las 6 columnas quedan con su botón y el `data-status` correcto.
- [x] 1.3 Agregar la regla CSS `.badge-count-circular` (ancho/alto fijos iguales,
  `border-radius: 50%`, `display:flex`, `align-items:center`, `justify-content:center`) al bloque
  `<style>` ya existente dentro del mismo `TEXTO` de `CONTROL_FORM_17042365` (o a
  `CSS_AJUSTES_MISTAREAS`, `170772588`, vía `modificar_control` si se prefiere mantener el CSS
  aparte del HTML). Verificar la regla presente en el `form.json` fresco tras compilar.

## 2. Modal y grilla compartida de detalle por columna

- [x] 2.1 Con `crear_control`, crear la modal `modal-tareas-columna` (tipo 33, `CLASE: modal-xl`,
  mismo nivel que `modal-archivados`), con título dinámico (a completar por JS con el nombre del
  estado al abrirla).
- [x] 2.2 Con `crear_control`, crear la grilla `GRID_TAREAS_COLUMNA` (SELGRID, `COD_TIPO_CONTROL
  20`) dentro de `modal-tareas-columna`, con columnas `COD_ASIGNACION_JK3` ("Tarea"),
  `NOMBRE_ASIGNACION` ("Nombre") y una columna de acción (`BTN_VER`, "Ver detalle") con el mismo
  markup que ya usa `ver-detalle-archivados` (`<div class="icon-ellipsis"></div>` dentro de un
  `<button>` sin fondo, borde `#ddd`, `border-radius: 0.5rem`).
- [x] 2.3 Correr `compilar_y_previsualizar` y verificar en frío (`form.json`/`form.html`, buscando
  los IDs puntuales) que `modal-tareas-columna`, `GRID_TAREAS_COLUMNA` y los 6 botones
  `btn-ver-columna` quedaron creados con las propiedades esperadas antes de seguir con la lógica
  JS.

## 3. Lógica JS: abrir la modal con las tareas de la columna

- [x] 3.1 En `eventos/170421183-FORM_SCRIPTS.js` (sección `SCRIPT`), agregar el handler de click
  delegado para `.btn-ver-columna` (`$(document).on('click', '.btn-ver-columna', ...)`, ya que los
  botones se generan dentro de un HTMLBOX estático) que lea el `data-status` del botón clickeado.
- [x] 3.2 Implementar la función `abrirModalTareasColumna(estadoBD)` que construya el array de
  filas combinando `.kanban-card[data-activa="true"]` de la columna con `data-status = estadoBD`
  (resolviendo cada tarjeta a su tarea vía `window.tareasMap`) más
  `window.kanbanPaginacion[estadoBD].tareas` — el mismo criterio que ya usa `actualizarContadores()`
  para el total de esa columna (no reimplementar el cálculo del conteo por separado). Verificar
  que, para una columna con N en su indicador circular, la función arma exactamente N filas.
- [x] 3.3 Volcar las filas a `GRID_TAREAS_COLUMNA` con `FuncionesGrillas.llenarGrillaConPost`
  (mismo helper que ya usa `GRID_ARCHIVADOS`), setear el título de `modal-tareas-columna` con el
  nombre visible del estado, y mostrar la modal. Verificar manualmente abriendo cada una de las 6
  columnas y comparando el listado contra las tarjetas visibles + pendientes de paginación de esa
  columna.
- [x] 3.4 Cablear el botón `BTN_VER` de cada fila de `GRID_TAREAS_COLUMNA` para invocar
  `verDetalleTarea(codAsignacion)` con el `COD_ASIGNACION_JK3` de esa fila (mismo patrón que
  `ver-detalle-archivados` sobre `GRID_ARCHIVADOS`), sin implementar lógica de carga de datos
  adicional. Verificar que el detalle abierto desde la modal muestra los mismos datos que al
  clickear la tarjeta equivalente en el tablero.

## 4. Compilación final

- [x] 4.1 Correr `compilar_y_previsualizar` sobre el formulario con la tanda completa de cambios
  (controles + eventos) y confirmar `exitoso: true` antes de dar la tarea por terminada.
- [x] 4.2 Releer `form.json`/`form.html` en frío (buscando los IDs puntuales: las 6 columnas,
  `modal-tareas-columna`, `GRID_TAREAS_COLUMNA`) y confirmar que el indicador circular, el botón
  `icon-eye` y la modal renderizan como se espera (ej. `<button>` real, no `input type="hidden"`).

## Testing automatizado (Playwright)

- [x] 5.1 Actualizar `playwright/specs/misTareas.spec.js` con un caso que abra el tablero, lea el
  número del indicador circular de una columna con al menos una tarea, haga click en su botón
  `icon-eye`, y verifique que `GRID_TAREAS_COLUMNA` muestra esa misma cantidad de filas y solo
  tareas de ese estado.
- [x] 5.2 Agregar un caso que, desde una fila de `GRID_TAREAS_COLUMNA`, haga click en "Ver detalle"
  y verifique que se abre el modal de detalle de tarea con el `COD_ASIGNACION_JK3` esperado.

## Verificación manual

- [x] 6.1 Confirmar visualmente (captura) que el indicador de cada columna se ve circular y no
  rectangular, y que el header de `EN_CURSO` sigue mostrando su botón de pausa junto al nuevo
  `icon-eye` sin solaparse — requiere confirmación explícita del desarrollador, ya que es un
  aspecto de layout/diseño que Playwright no evalúa visualmente.
