## Context

`cFuncionesGrillas.js` (`JK3-ADA/Forms/170421183-misTareas/api/cFuncionesGrillas.js`) envuelve DataTables +
el plugin Select de terceros. `recargarGrilla` construye el DataTable con `deferRender: true` (ver
`datatableOptions` dentro de `recargarGrilla`) y, cuando `$("#"+id).data("multiseleccion") == "1"`, activa
`datatableOptions.select = { style: 'multi', selector: 'td:first-child' }`.

`FuncionesGrillas.seleccionar(valor, id)` llama a `.DataTable().rows(valor).select()` y
`FuncionesGrillas.seleccion(valor, id, estado, evento)` llama a `.DataTable().row(valor).select(estado)`.
Ambos delegan en el plugin Select de DataTables, que internamente recorre los nodos `<tr>` de las filas a
seleccionar y lee una propiedad de su `style`. Ver proposal.md - Why para el error observado y el contexto
de origen (picker de etiquetas de `abm/misTareas`).

## Goals / Non-Goals

**Goals:**
- Que `seleccionar`/`seleccion` funcionen de forma confiable llamados inmediatamente después de
  `llenarGrilla`/`recargarGrilla`, sin excepción, en cualquier grilla con multiselección activa.
- Mantener intacto el comportamiento de selección manual (click).

**Non-Goals:**
- No se rediseña el mecanismo de carga de datos de la grilla (`recargarGrilla`) más allá de lo necesario
  para que la selección programática funcione.
- No se resuelve el preselect puntual de `grillaSelEtiqueta` en `FORM_SCRIPTS.js` (ver proposal.md - Impact).
- No se toca el plugin Select de DataTables en sí (es código de terceros minificado, fuera del repo).

## Decisions

- **Diagnóstico primero, antes de tocar código**: con `deferRender: true`, DataTables no crea el nodo
  `<tr>` real de una fila en el DOM hasta que esa fila efectivamente se dibuja (`draw`) — y el plugin
  Select, al seleccionar por índice, necesita ese nodo ya existente para leer/actualizar su `style`/clases.
  Esta es la hipótesis de causa raíz más consistente con el stack trace y con que la selección manual (que
  solo ocurre sobre filas ya dibujadas en pantalla) sí funciona. Antes de implementar cualquier fix, la
  primera tarea debe confirmar esta hipótesis reproduciendo el error y agregando logging/breakpoints
  puntuales alrededor de la llamada a `.select()` (fila/nodo involucrados, estado de `deferRender`), en vez
  de asumir y parchear a ciegas.
- **Fix a nivel de `cFuncionesGrillas.js`, no de los eventos consumidores**: el fix va en `seleccionar`/
  `seleccion` (y, si hace falta, en el timing de `recargarGrilla`), para que cualquier grilla multiselección
  de la plataforma se beneficie — no solo `grillaSelEtiqueta`. Alternativa descartada: arreglarlo solo en
  `marcarFilasSeleccionadasGrilla` (FORM_SCRIPTS.js) — eso dejaría el bug latente para cualquier otro
  formulario/control que intente seleccionar por código.
- **Enfoque de fix preferido (a confirmar en diagnóstico)**: asegurar que el nodo de la fila a seleccionar
  ya esté materializado en el DOM antes de invocar `.select()` — por ejemplo forzando la construcción del
  nodo (`.row(idx).node()`/`.draw(false)` puntual) o encadenando la selección programática a un evento
  `draw`/`init` ya disparado por el DataTable, en vez de deshabilitar `deferRender` globalmente (que
  degradaría el rendimiento de grillas grandes, motivo original de esa opción). Mantener el fix acotado a
  `seleccionar`/`seleccion` para no alterar el resto del ciclo de vida de `recargarGrilla`.
- **Estilo**: seguir `jk3-javascript-conventions` — jQuery exclusivamente para DOM, `let`/`var` (nunca
  variables implícitas), sin `eval`/`alert` directo. No borrar el código viejo de `seleccionar`/`seleccion`
  al modificarlo: comentar lo que se reemplace con `// <fecha> - <desarrollador> - <motivo>` si corresponde,
  siguiendo el formato de workaround del repo.

## Addendum (durante implementación)

**Desviación confirmada por el desarrollador**: al implementar, `JK3-ADA/Forms/170421183-misTareas/api/
cFuncionesGrillas.js` resultó estar montado como **solo lectura** en este checkout (no existe tampoco
ninguna tool MCP para escribir archivos de `api/`, a diferencia de `eventos/*.js`). El desarrollador
confirmó explícitamente no tocar ese archivo. Esto invierte la decisión original ("Fix a nivel de
`cFuncionesGrillas.js`, no de los eventos consumidores"): el fix se implementó en los dos call sites
consumidores dentro de `eventos/170421183-FORM_SCRIPTS.js` (`cargarGrillaSelEtiqueta` y
`cargarGrillaSelEtiquetasFiltro`), usando el método ya existente `FuncionesGrillas.llenarGrillaConPost(id,
data, onComplete)` -- que `cFuncionesGrillas.js` ya expone sin modificarlo -- enganchando la llamada a
`marcarFilasSeleccionadasGrilla` al evento `init` del DataTable (que ya se dispara después del primer
`draw`, con los nodos `<tr>` materializados) en vez de llamarla de forma síncrona inmediatamente después
de `llenarGrilla`.

**Consecuencia de alcance**: el fix queda acotado a `grillaSelEtiqueta`/`grillaSelEtiquetasFiltro` (los
dos consumidores conocidos de este patrón en `misTareas`), no a nivel de plataforma como se buscaba
originalmente -- cualquier otro formulario/control que arme su propia grilla multiselección y llame a
`FuncionesGrillas.seleccionar`/`seleccion` de forma síncrona justo después de `llenarGrilla` seguiría
expuesto al mismo bug, ya que la causa raíz en `cFuncionesGrillas.js` no se tocó. Dado que es un archivo
"copia por formulario" (ver proposal.md - Impact), un desarrollador con ese archivo en modo editable en su
propio checkout podría aplicar ahí el fix original de este design si en el futuro hace falta
generalizarlo.

## Addendum 2 (corrección de causa raíz, verificación manual del desarrollador)

**El primer fix (solo `llenarGrillaConPost` + enganchar al evento `init`) no alcanzó**: el
desarrollador probó manualmente contra la instancia real (con refresh fuerte, confirmando que el cambio
de FORM_SCRIPTS.js ya estaba activo) y el mismo error siguió apareciendo. Pidió además el contenido real
de `cFuncionesGrillas.js` tal como corre en el servidor -- resultó ser una versión bastante más extensa y
distinta de la que está montada (de solo lectura) en este VFS/checkout (tiene `gridState`, exportación
CSV/Excel, formateo `jk_Moneda`/`jk_Numero`, menú contextual de columnas, etc., ausentes en el archivo
local). El VFS local está desactualizado respecto del servidor real para este archivo -- la hipótesis de
causa raíz original (timing de `deferRender` antes del primer `draw`) se basó en el archivo
desactualizado y quedó parcialmente invalidada.

**Causa raíz real, confirmada contra el código del servidor**: en el `recargarGrilla` real,
`grillaSelEtiqueta`/`grillaSelEtiquetasFiltro` tienen `data-PAGINADO="0"` en el HTML, interpretado por el
código como paginación **activada** (`paging: (paginado == "0")`). Combinado con `deferRender: true`
(siempre activo), el plugin Select de DataTables solo materializa el `<tr>` de las filas que pertenecen a
la página actualmente dibujada -- si una etiqueta ya asociada cae en un índice más allá de la primera
página (largo de página por defecto de DataTables, 10), su nodo nunca llega a crearse, y
`FuncionesGrillas.seleccion`/`seleccionar` fallan con "Cannot read properties of undefined (reading
'style')" sin importar en qué momento se los llame -- el enganche al evento `init` (primer intento de fix)
no resuelve esto porque el problema no es de timing sino de qué filas llegan a tener nodo en absoluto.

**Fix corregido** (ver `eventos/170421183-FORM_SCRIPTS.js`): antes de recargar cada uno de estos dos
pickers, se fuerza `$('#<id>').data('paginado', '1')` para desactivar la paginación de ese control
puntual (que de todos modos ya es una lista con scroll -- `scrollY: true` -- pensada para scrollear, no
para paginar). Con paginación desactivada, la única "página" es el dataset completo, así que todas las
filas quedan materializadas en el DOM en el primer (y único) draw, sin importar su índice. Se mantiene
`llenarGrillaConPost` (enganchar el marcado al evento `init`) como capa adicional de seguridad, aunque ya
no es la pieza que resuelve el bug por sí sola.

**Pendiente**: el desarrollador todavía no confirmó si este fix corregido (con el cambio de paginado)
resuelve el error en la instancia real -- queda para la Tarea 4 (verificación manual).

## Risks / Trade-offs

- [Forzar la materialización del nodo antes de seleccionar podría introducir un `draw()` extra] →
  Mitigación: acotar el `draw()`/`node()` forzado solo a la fila puntual que se está seleccionando, no a
  toda la tabla, y verificar en pruebas manuales que no haya parpadeo visible ni pérdida de la página actual.
- [La hipótesis de causa raíz (timing de `deferRender`) podría no ser exacta] → Mitigación: la tarea de
  diagnóstico debe confirmarla con evidencia real (breakpoint/log) antes de aplicar el fix; si la causa es
  otra, ajustar el enfoque sin tocar el alcance ya definido en proposal.md/specs.
- [Cambiar el timing de selección podría afectar algún otro consumidor de `seleccionar`/`seleccion` que hoy
  "funciona" por casualidad con el bug ya presente (poco probable, dado que hoy tira excepción)] →
  Mitigación: validar manualmente el picker de etiquetas de `abm/misTareas` (criterio de aceptación de la
  tarea #6781) después del fix.
