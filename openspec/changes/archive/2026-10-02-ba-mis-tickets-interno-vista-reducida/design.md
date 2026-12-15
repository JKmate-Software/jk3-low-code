## Context

`GRID_MISTICKETS` se llena en `eventos/170421179-FORM_SCRIPTS.js`: una función arma el array
`resultados` fila por fila (formateando `COD_RECLAMO`, defaults "SIN ASIGNADO", el bloque de
`AGENDA` con ícono, `ULTIMA_ACTUALIZACION` vía `tiempoTranscurrido(...)`) y lo pasa a
`FuncionesGrillas.llenarGrillaConPost("GRID_MISTICKETS", ...)`. Ese mismo bloque ya construye HTML
condicional por fila (no usa `ONPINTARCELDA`). Ver proposal.md - Why / What Changes.

## Goals / Non-Goals

**Goals:**
- Alternar el formato de columnas sin pegarle de nuevo al webservice cada vez que el usuario
  tilda/destilda el checkbox.
- Mantener el checkbox totalmente ajeno al mecanismo de conteo/reset de filtros de
  `misTicketsInterno/filtros-siempre-visibles`.

**Non-Goals:**
- No se cambia el webservice/procedure que trae los datos (ver proposal.md - Fuera de alcance).
- No se migra el armado de filas a `ONPINTARCELDA`.

## Decisions

- **Reusar el bloque de armado de `resultados`, no `ONPINTARCELDA`**: el formateo condicional de
  columnas (NRO, AGENDA, ACTUALIZADO) ya vive en la función que arma `resultados` antes de
  `llenarGrillaConPost`. Se parametriza esa misma función con el estado de `chk_modo_reducido` en
  vez de introducir `ONPINTARCELDA` para columnas que hoy no lo usan — evita duplicar la lógica de
  formateo en dos mecanismos distintos dentro del mismo evento.
- **Cachear la última respuesta cruda del webservice en una variable de módulo** (ej.
  `ultimosResultadosCrudos`, declarada en `SCRIPT`) y, al togglear `chk_modo_reducido`, volver a
  armar `resultados` y llamar `llenarGrillaConPost` a partir de esa caché en vez de reinvocar el
  webservice. Alternativa descartada: recargar siempre desde el webservice al togglear — se
  descarta porque el modo reducido es puramente de presentación (no cambia qué datos se piden) y
  reinvocar el webservice en cada toggle agrega latencia/carga de red sin necesidad.
- **Truncado vía CSS, no recorte de string en JS**: cada celda afectada (`ASUNTO`, `CLIENTE`,
  `RESPONSABLE`, `AGENDA`) se envuelve en un `<span>` con una clase que aplica `white-space: nowrap`,
  `overflow: hidden`, `text-overflow: ellipsis` solo cuando `chk_modo_reducido` está tildado. Se
  descarta truncar el string en JS con `substring(...)` porque no se adapta de forma continua al
  ancho real disponible (apertura/cierre del sidebar).
  - **Corrección post-implementación**: la primera versión usó `max-width: 100%` (una sola clase
    `.vista-reducida-truncado` para todas las columnas), buscando que el límite fuera relativo al
    ancho real de la celda (y por lo tanto se recalculara solo al abrir/cerrar el sidebar). Al
    probarlo en el formulario real, `100%` resultó un no-op: `<td>`/`<th>` de esta grilla (DataTables
    con layout automático) se agrandan para ajustarse al contenido en vez de tener un ancho propio
    acotado, así que "el 100% de un padre que crece con el hijo" nunca trunca nada — se vio la
    columna igual de ancha que antes. Se reemplaza por un límite absoluto en `vw` (relativo al
    viewport, no al padre): `.vista-reducida-truncado` (`ASUNTO`/`CLIENTE`/`RESPONSABLE`) a `14vw`,
    y `.vista-reducida-truncado-agenda` (una línea de `AGENDA`) a `11vw`. Esto sí trunca siempre,
    aunque ya no se recalcula al abrir/cerrar el sidebar (el viewport no cambia con eso) — se acepta
    ese trade-off (confirmado con el desarrollador) porque lo prioritario es que el `...` funcione de
    entrada; lograr que además seguiera el ancho real de la celda hubiera requerido forzar
    `table-layout: fixed` + anchos `%` por columna en toda la grilla, un cambio de mayor alcance no
    pedido.
- **Tooltip vía atributo `data-bs-toggle="tooltip"` + `title` con el texto completo**, agregado en
  el mismo `<span>` solo en modo reducido, reusando el mecanismo ya presente en
  `CONTROL_FORM_17042217`. Como `llenarGrillaConPost` reemplaza el DOM de la grilla en cada render,
  es necesario reinicializar los tooltips de Bootstrap (`$('[data-bs-toggle="tooltip"]').tooltip()`)
  después de cada llamada a `llenarGrillaConPost`, tanto en la carga normal de la grilla como al
  togglear el checkbox — no alcanza con inicializarlos una sola vez en `onLoad`.
  - **Excepción en `AGENDA`**: mantiene el mismo layout de 2 líneas (evento + fecha) que el modo
    normal en vez de colapsarlo a una sola línea (feedback visual post-implementación: en una sola
    línea quedaba "muy largo"), quitando únicamente el ícono `icon-calendar` (no entra en el ancho
    compacto de la columna). Cada línea se trunca por separado (clase
    `.vista-reducida-truncado-agenda`, sin `data-bs-toggle`/`title` propio), y el `data-bs-toggle=
    "tooltip"` + `title` con el texto completo (evento + fecha) se pone en el `<div>` que envuelve
    ambas líneas, para que el hover sobre cualquiera de las 2 muestre un único tooltip combinado.
- **`tiempoTranscurrido(...)` no se modifica**: al no estar definida en los archivos ya tomados de
  este formulario (ver proposal.md - Especificaciones técnicas de la tarea original), se post-
  procesa el string que devuelve quitándole el prefijo "hace " (regex `/^hace\s+/i`) solo cuando
  `chk_modo_reducido` está tildado, en vez de tocar esa función global y arriesgar efectos en otros
  formularios que la usen.
- **Checkbox y su listener**: `chk_modo_reducido` se crea con `crear_control` dentro de
  `CONTROL_FORM_17042222`. Su evento `change` llama a la misma función de render de la grilla
  (parametrizada según el punto anterior) usando la caché de resultados crudos, y no toca ni la
  función que cuenta filtros activos ni el handler `BTN_LIMPIAR_CLICK`.
- **ID del checkbox con `_` en vez de `-`**: la propuesta original pedía `chk-modo-reducido`. Al
  aplicar la task 1.2, `crear_evento_control` generó `NOMBRE_FUNCION: "chk-modo-reducido_CHANGE"`
  tal cual (sin sanitizar los guiones), un nombre de función JS inválido que rompía la carga del
  formulario (`Uncaught SyntaxError: Unexpected token '-'`). Un reintento idéntico de
  `crear_evento_control` reprodujo el mismo resultado, descartando un glitch transitorio. Otros
  controles de este formulario con guiones en su `ID` (`select-cliente`, `input-nro-ticket`) tienen
  nombres de función sanitizados (guion→guion bajo + mayúsculas) o el fallback genérico
  `CONTROL_FORM_<id>_<EVENTO>`, nunca el ID crudo con guiones — por lo que esto se trata como un
  bug puntual del paso de generación de nombre para esta combinación control+evento en esta
  instancia, no algo corregible con las tools disponibles. Confirmado con el desarrollador: se
  cambia el `ID` a `chk_modo_reducido` (guion bajo) en vez de depender de que se corrija la
  plataforma.

## Risks / Trade-offs

- [Cachear la respuesta cruda en una variable de módulo] → si el usuario aplica un filtro nuevo
  sin recargar la página, la caché se reemplaza en la misma función que ya arma `resultados` al
  recargar la grilla por filtro, así que no queda desactualizada entre un refresh de filtro y un
  toggle del checkbox.
- [Truncado por `%` en vez de columnas de ancho fijo] → en pantallas muy angostas el truncado
  puede activarse más agresivamente de lo esperado; aceptable porque el objetivo explícito del
  pedido es que el layout responsive no se rompa, priorizando eso sobre mantener un ancho mínimo
  de texto visible.
