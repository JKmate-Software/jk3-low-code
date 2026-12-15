## Context

Ver `proposal.md` - Why/What Changes para la motivación. Este documento cubre cómo reestructurar los
dos gates de `_usuario.ES_ADMIN` ya existentes en `abm/misTareas` (`170421183-misTareas`) sin
duplicar el criterio ni dejar una rama inconsistente entre el panel manual y la restauración desde
URL.

Código actual relevante (antes de este change):

- `eventos/170421183-FORM_ONLOAD.js` líneas 108-116: oculta `BTN_FILTROS`/`BTN_ARCHIVADOS` completos
  si `_usuario.ES_ADMIN !== 1`.
- `eventos/170421183-FORM_ONLOAD.js` líneas 118-140: solo si `_usuario.ES_ADMIN === 1 &&
  hayFiltrosTareasEnURL`, restaura todos los valores de filtro desde `filtroTareasURL` y expande
  `COLLAPSE_FILTROS`; en cualquier otro caso (incluido admin sin filtros en URL), solo fija el select
  Desarrollador al propio usuario.
- `eventos/170421183-FORM_SCRIPTS.js` líneas 77-97: si no-admin y hay filtros en URL, limpia **todos**
  los parámetros de `PARAMS_FILTRO_TAREAS` de la URL; si es admin y hay filtros en URL, vuelca
  `filtroTareasURL` completo a las variables de filtro (`codDesarrolladorFiltro`, etc.); en cualquier
  otro caso, `codDesarrolladorFiltro = codDesarrollador` (el propio).

Decisión de alcance ya tomada con el desarrollador: paridad total para no-admin salvo el filtro de
desarrollador (ver `proposal.md` - "Coordinación con otros changes en vuelo" para los changes que
tocan estas mismas líneas).

## Goals / Non-Goals

**Goals:**
- Mover el gate de `ES_ADMIN` del botón `BTN_FILTROS` al control puntual `CONTROL_FORM_17042370`.
- Que la restauración/limpieza de filtros de URL deje de ser todo-o-nada por `ES_ADMIN`: solo
  `desarrollador`/`desarrolladorNombre` quedan condicionados a ser admin.
- Un único punto de verdad para "¿puedo ver/usar el filtro de desarrollador?" (`esAdmin`), sin
  repetir `_usuario.ES_ADMIN !== 1`/`=== 1` como literal en más de los lugares estrictamente
  necesarios.

**Non-Goals:**
- No se cambia el mecanismo visual del panel (collapse vs. popover) — eso es
  `ba-mis-tareas-filtros-popover`, change separado.
- No se agrega ninguna función nueva de recarga de datos — se reusa `recargarTareas()` y
  `actualizarURLDesdeFiltrosTareas()` ya existentes.
- No se toca `BTN_ARCHIVADOS` más allá de dejar de estar atado al mismo bloque `if` que
  `BTN_FILTROS` (su clase `ms-auto` deja de aplicarse condicionalmente, ver Decisión 3).

## Decisions

### Decisión 1 — Gate único `esAdmin` reutilizado en los tres puntos
En vez de repetir `_usuario.ES_ADMIN === 1` como literal en `FORM_ONLOAD.js` y `FORM_SCRIPTS.js` por
separado, se declara `const esAdmin = _usuario.ES_ADMIN === 1;` al inicio de `FORM_SCRIPTS.js` (ya es
el primer archivo que se ejecuta, `codDesarrollador`/`codUsuario` ya siguen el mismo patrón ahí) y se
reusa esa constante en `FORM_ONLOAD.js` (variables declaradas en `SCRIPT` son visibles para los demás
eventos del formulario, mismo patrón que `codDesarrollador`/`filtroTareasURL`/`hayFiltrosTareasEnURL`
ya usado en este mismo formulario).
Alternativa descartada: dejar el literal repetido en cada punto — más simple de revisar línea a
línea pero reintroduce el riesgo de gates inconsistentes que motivó este change.

### Decisión 2 — Limpieza de URL: solo los dos parámetros de desarrollador
`limpiarFiltrosTareasDeURL()` hoy limpia todos los parámetros de `PARAMS_FILTRO_TAREAS`. Se agrega
una función específica `limpiarFiltroDesarrolladorDeURL()` que solo elimina `desarrollador` y
`desarrolladorNombre`, y se llama a esa en vez de `limpiarFiltrosTareasDeURL()` cuando `!esAdmin &&
hayFiltrosTareasEnURL`. `limpiarFiltrosTareasDeURL()` se deja intacta (sigue usándose en
`BTN_LIMPIAR_FILTROS_CLICK` u otro evento que limpie todo); no se modifica su firma ni su alcance.
Alternativa descartada: parametrizar `limpiarFiltrosTareasDeURL(excluir)` para reusar la misma
función — se descarta porque cambia la firma de una función ya usada en otro punto del código sin
necesidad (afecta superficie de cambio sin beneficio real).

### Decisión 3 — `FORM_ONLOAD.js` líneas 108-116: separar el gate de `BTN_FILTROS` del de
`CONTROL_FORM_17042370`
El bloque pasa de:
```js
if (_usuario.ES_ADMIN !== 1) {
  $('#BTN_FILTROS').parent().addClass('d-none');
  $('#BTN_ARCHIVADOS').parent().addClass('ms-auto');
  // oculta columna Desarrollador de GRID_ARCHIVADOS
}
```
a dos bloques independientes:
1. Un bloque `if (!esAdmin) { ... }` que solo oculta `CONTROL_FORM_17042370` (y su `.parent()` si el
   control está envuelto en un contenedor propio con label, verificar en `form.html` tras compilar)
   y mantiene el ocultamiento de la columna "Desarrollador" en `GRID_ARCHIVADOS` (ese ocultamiento no
   está mencionado en los objetivos de la tarea como algo a cambiar, y sigue siendo sobre el mismo
   dato sensible — qué desarrollador tiene cada tarea archivada — así que se preserva ligado a
   `esAdmin`, no a la visibilidad de `BTN_FILTROS`).
2. La clase `ms-auto` de `BTN_ARCHIVADOS` se evalúa aparte: si su único propósito era compensar la
   ausencia visual de `BTN_FILTROS` en la barra superior para no-admin, y `BTN_FILTROS` ahora siempre
   está presente, `ms-auto` ya no debería aplicarse condicionalmente — se elimina esa línea en vez de
   mantenerla bajo un gate que ya no tiene sentido. Confirmar visualmente contra `form.html`
   compilado que la barra superior sigue alineada correctamente sin ese ajuste (criterio de
   aceptación informal, no automatizable por este change).
El código reemplazado se comenta con fecha + desarrollador (convención del repo para no borrar
código sin dejar rastro, ver `jk3-javascript-conventions`), no se borra sin dejar traza.

### Decisión 4 — `FORM_ONLOAD.js` líneas 118-140: restauración de filtros ya no depende de
`esAdmin` como gate completo
La condición `_usuario.ES_ADMIN === 1 && hayFiltrosTareasEnURL` pasa a ser `hayFiltrosTareasEnURL`
a secas para decidir si se expande `COLLAPSE_FILTROS` y se restauran los valores de los controles.
Dentro de ese bloque, la restauración puntual de `CONTROL_FORM_17042370`/`CONTROL_FORM_17042370_JKSEARCH`
desde `filtroTareasURL` se condiciona a `esAdmin` (si no es admin, esas dos líneas se saltean y en su
lugar se fija el valor al propio `codDesarrollador`/`_usuario.ALIAS`, igual que ya hace hoy la rama
`else`). El resto de las líneas de restauración (Desarrollador responsable, Prioridad, Estado, Tipo,
Empresa, Código de tarea, fechas) se ejecutan sin condicionar a `esAdmin`.
Como `FORM_SCRIPTS.js` (Decisión 2) ya garantiza que `desarrollador`/`desarrolladorNombre` fueron
eliminados de la URL antes de llegar a este punto para no-admin, `filtroTareasURL.codDesarrollador`
llega `undefined` en ese caso de todas formas — la condición explícita en `FORM_ONLOAD.js` es
redundante con eso pero se deja igual, por claridad de lectura y porque no depender implícitamente
de un efecto secundario de otro archivo hace el código más fácil de auditar en el futuro.

### Decisión 5 — Hallazgos de la verificación en vivo (2026-10-01, post-implementación)

El panel de filtros nunca había sido accesible para un no-admin antes de este change (todo el botón
`BTN_FILTROS` estaba oculto), así que varios casos quedaron sin contemplar en el proposal/spec
originales y solo aparecieron al probar en vivo contra la instancia real:

- **Colisión de nombre `esAdmin`**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js:166` ya
  declara `const esAdmin = _usuario.DE_CREAR === 1;` (criterio distinto, para el menú lateral), y
  ese script comparte scope global con los eventos del formulario -- rompía la página entera
  (`SyntaxError: Identifier 'esAdmin' has already been declared`). Se renombró la constante de este
  change a `esAdminMisTareas` en `FORM_SCRIPTS.js`/`FORM_ONLOAD.js`, con un comentario explícito para
  que no se vuelva a simplificar al nombre corto.
- **`CONTROL_FORM_17042369` ("Desarrollador responsable")**: el proposal.md original no lo había
  enumerado ni como exclusivo de admin ni como filtro de uso libre -- expone el mismo dato sensible
  que el select Desarrollador, así que se agrupó con él (oculto para no-admin, excluido de
  restauración/limpieza de URL, mismo tratamiento que `desarrollador`/`desarrolladorNombre`).
- **Badges "Mis tareas"/"Todo el equipo" (`CONTROL_FORM_17042398`/`17042400`)**: viven dentro del
  mismo panel (`CONTROL_FORM_17042397`) y "Todo el equipo" equivale a vaciar el select Desarrollador
  -- quedaban accesibles para no-admin una vez que `BTN_FILTROS` dejó de estar oculto, permitiendo
  bypassear la restricción con un solo click. Se ocultan junto con `CONTROL_FORM_17042370`.
- **`BTN_LIMPIAR_FILTROS_CLICK.js` vaciaba el filtro de desarrollador sin condicionar a admin**: antes
  inofensivo porque el botón era inalcanzable para no-admin; ahora, para no-admin, "Limpiar" fuerza el
  valor al propio desarrollador en vez de vaciarlo (mismo criterio que la restauración de URL). De
  paso se agregó la llamada a `actualizarBadgesFiltroDesarrollador(codDesarrolladorFiltro)` que ya
  hacían `BTN_BUSCAR_FILTROS_CLICK.js` y la restauración de URL, pero que "Limpiar" nunca invocaba --
  bug preexistente, no ligado a `esAdminMisTareas`, visible ahora que los badges son visibles.
- **Contador de filtros activos**: `obtenerCantidadFiltrosActivosTareas()` contaba
  `codDesarrolladorFiltro !== undefined` como filtro activo, pero para no-admin ese valor siempre es
  el propio desarrollador (forzado, sin control visible para cambiarlo) -- no es un filtro que el
  usuario eligió. Se excluye del conteo cuando `!esAdminMisTareas`.
- **`actualizarURLDesdeFiltrosTareas()` reflejaba el filtro forzado en la URL para no-admin**: aunque
  el valor nunca venía de la URL (sección anterior), la función igual escribía
  `desarrollador=<propio>&desarrolladorNombre=<alias>` en cada "Buscar"/"Limpiar". Se condiciona a
  `esAdminMisTareas`: para no-admin, esos cuatro parámetros nunca se escriben.

**Fixes bundleados en la misma sesión, sin relación con esta capability** (pedidos puntuales del
desarrollador mientras se verificaba en vivo, no forman parte del requirement de
admin-exclusividad):
- `CONTENEDOR_BOTONES_FILTRO` (170422531) pasó de `RESPONSIVE: "col-auto ms-auto"` a `"col-12"` para
  que `BTN_BUSCAR_FILTROS`/`BTN_LIMPIAR_FILTROS` queden en su propia fila debajo del panel.
- `CONTROL_FORM_17042371` ("Estado") se oculta para **todos** los usuarios (no solo no-admin) por no
  tener utilidad actual -- decisión temporal, no ligada a `ES_ADMIN`/`esAdminMisTareas`.

## Risks / Trade-offs

- [Riesgo] Quitar `ms-auto` de `BTN_ARCHIVADOS` sin gate podría desalinear la barra superior en algún
  caso de viewport angosto no contemplado → Mitigación: verificar visualmente con
  `capturar_vista_previa_formulario` tras compilar, para ambos roles (admin/no-admin), antes de dar
  la tarea por cerrada.
- [Riesgo] `ba-sync-badges-mistareas` y este change tocan el mismo rango de líneas 118-140 de
  `FORM_ONLOAD.js` → Mitigación: ya señalado en `proposal.md` - Impact; aplicar en secuencia, no en
  paralelo.
- [Riesgo] El ocultamiento de la columna "Desarrollador" en `GRID_ARCHIVADOS` (CSS inyectado vía
  `<style>`) queda ahora en un bloque `if` separado del de `CONTROL_FORM_17042370` pero con la misma
  condición (`!esAdmin`) — si en el futuro alguien cambia una condición sin tocar la otra, vuelven a
  quedar gates duplicados inconsistentes → Mitigación: ambos bloques quedan documentados en el mismo
  comentario explicando que comparten criterio intencionalmente.
