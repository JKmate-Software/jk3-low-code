## Context

En `JK3-ADA/Forms/170421179-misTicketsInterno/` los 9 badges de estado (`CONTROL_FORM_17042223`,
`COD_TIPO_CONTROL` 230) no tienen ningún handler de click propio en `eventos/` ni en `form.html`:
`FORM_SCRIPTS.js` ya asume que existen `filtrosActivos` (objeto con `filtrosActivos.filtro` como
string único) y que el click sobre `.badge-filtro` alterna exclusivamente la clase `badge-activo`
(visto en `BTN_LIMPIAR_CLICK.js`: `$('.badge-filtro').removeClass('badge-activo'); $('.badge-filtro
[data-filtro="todos"]').addClass('badge-activo')`). Ese comportamiento exclusivo es genérico de la
plataforma para controles `COD_TIPO_CONTROL` 230 (el mismo patrón que usa "Mis Tareas", fuera de
alcance de este change) y no vive en el código propio de este formulario.

`PROC_GET_TICKETS_ADMIN_PORTAL` (invocado desde `cargarTickets()` en `FORM_SCRIPTS.js`) solo acepta
un `P_ESTADO` single-value; no está en alcance modificarlo (ver proposal.md - Impact).

## Goals / Non-Goals

**Goals:**
- Reemplazar la selección exclusiva de badges por selección múltiple acumulativa, con estado por
  defecto y filtrado por unión, sin modificar `PROC_GET_TICKETS_ADMIN_PORTAL` ni ninguna otra lógica
  de BD.
- Desarmar el panel flotante y dejar los filtros secundarios siempre visibles, reubicando
  `BTN_LIMPIAR`.
- No afectar el comportamiento de badges de ningún otro formulario (`misTareas`, `misTickets`) que
  comparta el mismo tipo de control genérico.

**Non-Goals:**
- No se cambia el conjunto de estados ni la lógica de negocio de qué trae cada uno.
- No se generaliza el "modo multiselección" como una capacidad nueva del tipo de control 230 a
  nivel plataforma — el cambio queda acotado al JS propio de este formulario.

## Decisions

- **Override local del click de badges, sin tocar el tipo de control 230 a nivel plataforma**: se
  agrega un listener delegado propio en `FORM_SCRIPTS.js` sobre `#CONTROL_FORM_17042223` para
  `.badge-filtro` que reemplaza el toggle exclusivo genérico por un toggle independiente por badge.
  Alternativa descartada: pedir un cambio de plataforma al tipo de control 230 para que soporte
  "modo multiselección" en general — impacta a todos los formularios que usan badges (incluyendo
  `misTicketsInterno` 170421172-misTickets, explícitamente fuera de alcance) y requiere coordinar un
  cambio fuera de este formulario.
- **Estado de badges en un `Set`/array propio, no en `filtrosActivos.filtro` (string)**: se reemplaza
  el campo string único por una colección de claves de estado activas (ej. `estadosFiltroActivos`),
  inicializada con el default (todos menos `cancelados`/`finalizados`). `filtrosActivos.filtro` deja
  de usarse como clave de un único estado.
- **Filtrado por unión resuelto en el cliente, no en el SP**: `cargarTickets()` invoca
  `PROC_GET_TICKETS_ADMIN_PORTAL` sin `P_ESTADO` (como ya ocurre hoy cuando el filtro es "todos"),
  trayendo tickets de todos los estados sujeto al resto de los filtros, y el JS filtra el array
  `resultados` quedándose solo con los tickets cuyo estado pertenece a `estadosFiltroActivos` antes
  de pintarlos con `FuncionesGrillas.llenarGrillaConPost`. Alternativa descartada: enviar una lista
  de estados al SP (ej. CSV en `P_ESTADO`) — requeriría modificar `PROC_GET_TICKETS_ADMIN_PORTAL`,
  fuera de alcance de este change (ver proposal.md - Fuera de alcance / Impact).
- **Contador de filtros activos**: se extiende `obtenerCantidadFiltrosActivos()` para contar, en vez
  de "badge distinto de todos", la cantidad de badges que difieren del set por defecto (activados
  de más o desactivados de menos), sumado al resto de los filtros secundarios ya contemplados.
- **Cero badges activos → grilla vacía**: se adopta como comportamiento explícito (ver spec
  `misTicketsInterno/badges-estado-multiseleccion`, requisito "Comportamiento del listado con cero
  badges de estado activos") en vez de tratarlo como caso de error, por ser la lectura más directa
  de "unión de un conjunto vacío de estados".

## Risks / Trade-offs

- [El handler genérico de plataforma para `COD_TIPO_CONTROL` 230 podría seguir ejecutándose en
  paralelo al handler propio si no se lo neutraliza correctamente (ej. clases `badge-activo`
  quedando inconsistentes con `estadosFiltroActivos`)] → en la fase de `apply`, localizar primero
  dónde se dispara ese handler genérico (no está en los `eventos/` ni en `form.html` de este
  formulario) y confirmar cómo desactivarlo/interceptarlo limpiamente para este formulario antes de
  escribir el toggle propio.
- [Persistencia en URL de múltiples estados activos cambia el formato de un parámetro `filtro`
  single-value a una lista] → usar un formato simple (ej. CSV `filtro=tramite,iniciados`) y
  mantener retrocompatibilidad al leer: una URL vieja con un único valor sigue interpretándose como
  un set de un elemento.
- [Traer tickets de todos los estados en cada consulta (sin `P_ESTADO`) y filtrar en cliente puede
  traer más filas de las necesarias cuando el usuario tiene pocos badges activos] → aceptable dado
  el límite ya existente `P_CANTIDAD: 1000` y que es listado interno (volumen acotado); no se
  proyecta problema de performance, pero se deja anotado por si la agenda de datos crece.

## Migration Plan

- Cambios de estructura (desarmar panel, mover controles, eliminar `badge-todos`/`BTN_FILTROS`) vía
  tools MCP, seguidos de `compilar_y_previsualizar` (ver proposal.md - Impact).
- El spec `misTicketsInterno/filtros-panel-flotante` queda con sus requisitos `REMOVED`; al
  archivar este change, `openspec-sync-specs` elimina ese contenido del spec principal.
- Sin rollback de datos (no hay cambios de esquema). Si hace falta revertir, es un rollback de
  código/estructura de formulario equivalente al de cualquier otro change de UI.
