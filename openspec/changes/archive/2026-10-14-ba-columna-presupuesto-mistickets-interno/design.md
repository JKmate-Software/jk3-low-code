## Context

`abm/misTicketsInterno` ya resuelve el presupuesto pendiente en dos capas independientes, que este
change extiende a 3 estados sin cambiar su arquitectura:

- **Backend** (`PROC_GET_TICKETS_ADMIN_PORTAL`): devuelve hoy `TIENE_PRESUPUESTO_PENDIENTE` y
  `TIENE_PRESUPUESTO_APROBADO` por fila, vía `EXISTS` sobre `RECLAMOS_COMPROBANTES` →
  `COMPROBANTES` → `TIPOS_COMPROBANTES` (ver `misTicketsInterno/fila-presupuesto-pendiente`).
- **Pintado de fila**: el evento de grilla
  `eventos/170421179-17042216-GRID_MISTICKETS_ONPINTARCELDA.js` llama a
  `FuncionesGrillas.pintarFila('GRID_MISTICKETS', <color>, fila)` dentro de un `setTimeout(..., 0)`
  cuando `item.TIENE_PRESUPUESTO_PENDIENTE === 1`. El evento va sobre el control `GRID_MISTICKETS`
  (no sobre una columna puntual), porque la plataforma busca
  `window[ID_GRILLA.toUpperCase() + "_ONPINTARCELDA"]`.
- **Columnas de la grilla**: `armarFilasGrilla(resultadosCrudos, modoReducido)` en
  `eventos/170421179-FORM_SCRIPTS.js` clona cada fila cruda (sin mutarla) y arma el HTML de cada
  columna según `chk_modo_reducido` (ver `misTicketsInterno/vista-reducida-grilla`) -- es el mismo
  lugar donde ya se arma `el.AGENDA`, `el.RESPONSABLE`, etc. `renderizarGrillaTickets` vuelve a
  llamar a `armarFilasGrilla` desde el cache `ultimosResultadosCrudos` al togglear el checkbox, sin
  reinvocar el webservice.

## Goals / Non-Goals

**Goals:**
- Agregar `TIENE_PRESUPUESTO_RECHAZADO` al mismo contrato de `PROC_GET_TICKETS_ADMIN_PORTAL`.
- Construir `el.PRESUPUESTO` dentro de `armarFilasGrilla`, siguiendo el mismo patrón ya usado para
  `el.AGENDA` (HTML distinto según `modoReducido`).
- Extender la prioridad de colores de `GRID_MISTICKETS_ONPINTARCELDA.js` a 5 niveles (crema,
  naranja, verde, rojo, default) sin tocar el mecanismo de `pintarFila`/`setTimeout` ya probado.

**Non-Goals:**
- No se migra el cálculo de `TIENE_PRESUPUESTO_PENDIENTE`/`TIENE_PRESUPUESTO_APROBADO` existentes
  a otro criterio -- solo se agrega el tercer flag con el mismo patrón de `EXISTS`.
- No se toca el mecanismo de `chk_modo_reducido`/`armarFilasGrilla` en sí (truncado, tooltips
  genéricos) -- la columna nueva solo se suma a ese patrón ya existente.
- No se resuelve en este change si el badge "Presupuesto pendiente" / stat-card `#stat-presupuesto-
  pendiente` (que ya filtran por `TIENE_PRESUPUESTO_PENDIENTE`) deben considerar también aprobado/
  rechazado -- quedan tal cual están hoy, fuera de alcance de la tarea #6328.

## Decisions

### Columna PRESUPUESTO se arma en armarFilasGrilla, no en un evento de columna aparte
Se agrega `el.PRESUPUESTO` dentro de `armarFilasGrilla`, igual que `el.AGENDA`/`el.RESPONSABLE`,
en vez de un evento `ONPINTARCELDA` por columna. Motivo: la plataforma ya resuelve el modo
reducido/normal ahí mismo (el parámetro `modoReducido` ya está disponible), y es el mismo
mecanismo que la columna `AGENDA` usa para alternar entre layout con ícono (modo normal) y layout
compacto con dots de usuario (modo reducido) -- reusar el patrón evita introducir un segundo
mecanismo de formateo condicional para la misma grilla.

Alternativa descartada: un evento `ONPINTARCELDA` de columna. Esa variante del evento es por
columna puntual (`window[ID_GRILLA + "_" + ID_COLUMNA + "_ONPINTARCELDA"]`, a diferencia del
`ONPINTARCELDA` a nivel de grilla que ya usa el pintado de fila) y no recibe el flag
`modoReducido` que sí tiene `armarFilasGrilla` -- habría que reconsultar `$('#chk_modo_reducido')`
dentro del evento, duplicando una fuente de verdad que `armarFilasGrilla` ya centraliza.

### Dots y texto apilado se arman con un helper común a partir de los 3 flags
Un helper `armarHtmlPresupuesto(el, modoReducido)` (nombre tentativo, a definir en `tasks.md`)
recibe los 3 flags ya presentes en la fila cruda (`TIENE_PRESUPUESTO_PENDIENTE`,
`TIENE_PRESUPUESTO_APROBADO`, `TIENE_PRESUPUESTO_RECHAZADO`) y devuelve el HTML de dots (modo
reducido) o texto apilado (modo normal), reutilizando `escaparAtributoHtml` ya definido en el
archivo para los tooltips. Mismo criterio de colores que la fila: amarillo=pendiente,
verde=aprobado, rojo=rechazado (el naranja de `GRID_MISTICKETS_ONPINTARCELDA.js` es exclusivo del
pintado de fila combinada -- la columna nunca combina colores en un solo indicador, cada estado
tiene su propio dot/línea).

### Pintado de fila: if/else if en cascada sobre los 3 flags, se mantiene el setTimeout + pintarFila
Se reemplaza el único `if (item.TIENE_PRESUPUESTO_PENDIENTE === 1)` por una cascada `if/else if`
que evalúa los 5 casos del `MODIFIED Requirement` en el mismo orden de prioridad, resolviendo un
único `color` (o ningún color) y llamando a `FuncionesGrillas.pintarFila` una sola vez al final --
se mantiene el `setTimeout(..., 0)` existente porque es lo que hace sobrevivir el pintado al
redraw de DataTables.

## Risks / Trade-offs

- **[Riesgo] El valor real de "rechazado/cancelado" en `RECLAMOS_COMPROBANTES.APROBADO` puede no
  ser `0`** (la tarea original solo lo asume) → Mitigación: antes de escribir el script de
  `db-scripts/`, confirmar contra el modelo de datos real (`query_database`/`extract_ddl` sobre
  `RECLAMOS_COMPROBANTES`, o revisar si existe otra columna de estado) cuál es el valor/condición
  correcta para "rechazado", documentado como paso explícito en `tasks.md`.
- **[Riesgo] Naranja/verde/rojo pueden no estar definidos como constantes de color reusables en
  este formulario** (solo existe el `#fffdf0` hardcodeado) → Mitigación: usar valores hex
  explícitos consistentes con los colores ya usados para los dots/texto de la columna PRESUPUESTO
  (mismo amarillo/verde/rojo en ambos lugares), definidos una sola vez y reusados entre
  `armarFilasGrilla` y `GRID_MISTICKETS_ONPINTARCELDA.js` si el evento permite importar esas
  constantes (si no, documentar los mismos valores hex en ambos archivos con un comentario
  cruzado).
- **[Riesgo] Reordenar columnas con `mover_columna_grilla` puede alterar IDs ya referenciados en
  JS** (`CONTROL_GRID_17042216_6` para ACTUALIZADO) → Mitigación: `mover_columna_grilla` reordena
  posición de visualización, no reasigna IDs de columna -- confirmar con
  `obtener_estado_formulario`/lectura fresca de `form.json` tras `compilar_y_previsualizar` que
  `CONTROL_GRID_17042216_6` sigue siendo el ID de ACTUALIZADO antes de dar el change por cerrado.

## Open Questions

Ninguna -- la única ambigüedad material (color de fila para aprobado+rechazado combinados) ya fue
resuelta con el desarrollador (naranja) y quedó reflejada en specs/tasks. El valor exacto de
"rechazado" en `RECLAMOS_COMPROBANTES.APROBADO` es una verificación técnica a hacer durante la
implementación (ver Risks), no una pregunta abierta de diseño.
