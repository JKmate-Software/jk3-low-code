## Context

El tablero de `abm/misTareas` es un único HTMLBOX (`CONTROL_FORM_17042365`, propiedad `TEXTO`) con
el markup estático de las 6 columnas (`POR INICIAR`, `INICIADA`, `REABIERTO`, `EN_CURSO`,
`FINALIZA DESARROLLO`, `FINALIZADA`), cada una con su propio `<span class="badge badge-count">`.
La cantidad se recalcula en `eventos/170421183-FORM_SCRIPTS.js` por `actualizarContadores()`,
sumando `.kanban-card[data-activa="true"]` ya en el DOM más `window.kanbanPaginacion[estadoBD]
.tareas` (carga progresiva — ver `carga-progresiva-tablero-kanban`). El formulario ya tiene un
patrón idéntico al que se pide acá: `BTN_ARCHIVADOS` abre `modal-archivados`
(`CLASE: modal-xl`) con una grilla `GRID_ARCHIVADOS` (`SELGRID`, `COD_TIPO_CONTROL 20`) poblada
vía `FuncionesGrillas.llenarGrillaConPost`, y desde esa grilla se abre el detalle de tarea
reutilizando `verDetalleTarea(codAsignacion)` (capability `ver-detalle-archivados`, ya archivada).
Ver proposal.md - Why / Impact.

## Goals / Non-Goals

**Goals:**
- Reusar el patrón ya construido de `modal-archivados`/`GRID_ARCHIVADOS`/`verDetalleTarea` en vez
  de inventar un mecanismo nuevo de modal+grilla+detalle.
- Una sola modal y una sola grilla compartida por las 6 columnas (no 6 modales/grillas separadas),
  distinguiendo la columna por el `data-status` del botón `icon-eye` que la abrió.
- Construir la lista de filas de la grilla enteramente client-side, con los mismos datos que ya
  usa `actualizarContadores()` — sin pegarle a un webservice nuevo.

**Non-Goals:**
- No se cambia la lógica de carga/filtrado de tareas por columna (`carga-progresiva-tablero-kanban`,
  drag & drop) — solo se agrega una forma de visualizarlas.
- No se modifica `modal-archivados`/`GRID_ARCHIVADOS` ni la capability `ver-detalle-archivados` —
  solo se reutiliza la función `verDetalleTarea`.
- No se agrega ninguna columna de edición/acción destructiva en `GRID_TAREAS_COLUMNA` (ej. mover
  de estado desde la grilla) — es de solo lectura + acceso a detalle, igual que pide la tarea.

## Decisions

### 1. Una sola modal/grilla compartida, no una por columna
**Decisión**: crear un único par `modal-tareas-columna` + `GRID_TAREAS_COLUMNA`, reutilizado por
las 6 columnas. El click en el `icon-eye` de una columna guarda su `data-status` (ej. en un
`data-*` del propio botón o una variable in-memory tipo `window.columnaModalActual`) antes de
abrir la modal, y el título de la modal + el filtrado de filas se arman en ese momento a partir de
ese estado.
**Alternativa descartada**: generar una modal+grilla por columna (6 pares). Se descarta porque
multiplica por 6 el número de controles a mantener (`crear_control` x6 modales + x6 grillas) sin
ganar nada funcional — el contenido es idéntico salvo el filtro de estado — y porque el patrón ya
existente (`modal-archivados`) tampoco lo hace así (es una modal fija para un único conjunto de
datos, pero la razón de compartir sigue aplicando: menos controles, misma lógica).

### 2. Origen de datos de la grilla: cálculo client-side igual que `actualizarContadores()`
**Decisión**: al abrir la modal para una columna con `data-status = X`, construir las filas de
`GRID_TAREAS_COLUMNA` combinando (a) los datos de `.kanban-card[data-activa="true"]` de esa
columna ya en el DOM (vía `window.tareasMap`, indexando por `COD_ASIGNACION_JK3` de cada tarjeta)
y (b) `window.kanbanPaginacion[X].tareas` (tareas de ese estado aún no renderizadas). Es el mismo
criterio que ya usa `actualizarContadores()` para el total del badge — garantiza que el número de
filas de la grilla coincide siempre con el contador visible de esa columna.
**Alternativa descartada**: pedir las tareas de la columna a un webservice nuevo. Se descarta
porque el dato ya está completo en memoria del lado cliente (`window.tareasMap` +
`window.kanbanPaginacion`) — agregar un webservice nuevo sería una ronda de red innecesaria y un
objeto más para declarar en `dependencias.json`, sin que la tarea lo pida.

### 3. Volcado a la grilla: `FuncionesGrillas.llenarGrilla`/`llenarGrillaConPost`
**Decisión**: usar el mismo helper que ya usa `GRID_ARCHIVADOS`
(`FuncionesGrillas.llenarGrillaConPost('GRID_TAREAS_COLUMNA', filas, callback)`), construyendo
`filas` como un array de objetos plano (no respuesta de webservice) con al menos
`COD_ASIGNACION_JK3` y `NOMBRE_ASIGNACION`.
**Alternativa descartada**: manipular el DOM de la grilla a mano con jQuery. Se descarta porque
`FuncionesGrillas` ya resuelve paginado/buscador de forma consistente con el resto del formulario
(ver `skills/api/api-grillas.md`), y es la convención vigente (`jk3-javascript-conventions`).

### 4. Columna de acción de la grilla: click de fila, con `verDetalleTarea`
**Decisión**: igual que `ver-detalle-archivados`, agregar un botón de acción (`BTN_VER` o similar,
mismo markup `<div class="icon-ellipsis"></div>` ya usado ahí) que invoque
`verDetalleTarea(codAsignacion)` con el `COD_ASIGNACION_JK3` de la fila. No se reimplementa carga
de datos — `verDetalleTarea` ya resuelve el detalle contra `window.tareasMap`.

### 5. Indicador circular: mantener la clase `badge-count` como hook de JS
**Decisión**: en el `TEXTO` de `CONTROL_FORM_17042365`, cambiar
`<span class="badge badge-count">0</span>` por
`<span class="badge-count badge-count-circular">0</span>` por cada una de las 6 columnas, y
agregar la regla CSS `.badge-count-circular` (ancho/alto fijos iguales, `border-radius: 50%`,
`display:flex`, centrado) en el bloque `<style>` ya existente dentro del mismo `TEXTO` (o en
`CSS_AJUSTES_MISTAREAS`, el control CSS ya dedicado a ajustes visuales de este formulario — ver
`170772588` en `form.json`). Se mantiene literalmente la clase `badge-count` porque
`actualizarContadores()` la usa como selector (`$(this).find('.badge-count').text(count)`) — no
hace falta tocar esa función.
**Alternativa descartada**: renombrar la clase a algo como `contador-circular` y actualizar el
selector en `actualizarContadores()`. Se descarta por ser un cambio innecesario a una función que
ya funciona bien — más superficie de cambio sin beneficio.

## Risks / Trade-offs

- **[Riesgo] Desincronización entre el conteo mostrado por `actualizarContadores()` y las filas de
  `GRID_TAREAS_COLUMNA`** si en el futuro cambia la lógica de conteo sin actualizar el mismo
  criterio en la construcción de filas de la modal → Mitigación: ambas lógicas viven en el mismo
  archivo (`FORM_SCRIPTS.js`) y se documenta explícitamente en tasks.md que el cálculo de filas
  debe reusar el mismo criterio (tarjetas activas + `kanbanPaginacion`), no reimplementarlo por
  separado.
- **[Riesgo] Columnas con compromiso/timer visual especial** (`EN_CURSO` tiene un botón de
  pausa adicional en su header) → la modificación del `TEXTO` de `CONTROL_FORM_17042365` debe
  preservar ese botón existente al insertar el `icon-eye` y el indicador circular, columna por
  columna, no con un reemplazo genérico que asuma headers idénticos.

## Addenda (ajustes pedidos durante la implementación)

A pedido explícito del desarrollador durante la implementación (no estaban en el proposal/design
original), se sumaron:
- Columnas `PRIORIDAD`, `EMPRESA`, `FECHA_COMPROMISO` y `AVANCE_HORAS` en `GRID_TAREAS_COLUMNA`
  (además de `COD_ASIGNACION_JK3`/`NOMBRE_ASIGNACION`/`BTN_VER` ya previstos), con el mismo formato
  `#D-<código>` + borde por prioridad que ya usa `GRID_ARCHIVADOS`.
- Exclusión de tareas `ES_DESCANSO` de la grilla (quedan contadas en el indicador circular de
  `EN_CURSO` pero no listadas) → rompe a propósito el invariante "N filas = N del indicador" para
  esa columna puntual cuando hay descansos activos (ver spec.md, Requirement "Modal con grilla de
  detalle de tareas de la columna").
- Tope `+99` + tooltip (`title`) en el indicador circular para cantidades de 3+ dígitos.
- Fix de `z-index`: `modal-tareas-columna` (agregado al final del `form.json`, ORDEN más alto)
  tapaba a `modal-detalle-tarea` al abrir el detalle desde su grilla — se fijaron ambos z-index
  explícitamente en `CSS_AJUSTES_MISTAREAS`.
- Fix de ancho de `GRID_TAREAS_COLUMNA`: al armarse con el modal todavía oculto, DataTables
  calculaba mal los anchos de columna hasta la primera interacción (buscador/orden) → se fuerza
  `DataTable().columns.adjust().draw(false)` al mostrar la modal.

## Open Questions

(ninguna — las decisiones de diseño quedaron resueltas con evidencia del propio formulario, sin
puntos que requieran confirmación del desarrollador antes de implementar)
