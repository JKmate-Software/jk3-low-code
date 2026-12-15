## Context

`GET_ACTUAL_HORARIOS_DES` hoy solo acepta `COD_DESARROLLADOR` y filtra
`HORARIOS_DESARROLLADORES.COD_DESARROLLADOR` (quién está físicamente trabajando ahora mismo en una
tarea). No tiene join contra `ASIGNACION_JK3.COD_DESARROLLADOR_RESP` en su `WHERE`, ni lo devuelve en
su `RETURNS`, por lo que no puede filtrar ni post-procesar en JS por el responsable de la tarea
directamente. `GET_ASIGNACION_DESARROLLADORES` ya resuelve ese mismo tipo de filtro (parámetro
`IN_COD_DESARROLLADOR_RESP`) y ya se invoca desde `recargarTareas()` para poblar el tablero kanban
general (`listaGeneral`) — esa misma respuesta, ya filtrada por responsable, es la fuente que se usa
para recortar el panel "En curso". Ver proposal.md - Why / segunda corrección.

**Corrección de alcance (tercera iteración, 2026-10-06)**: el panel "En curso" de la tarea #6231 es
la **columna kanban EN_CURSO** (`#EN_CURSO` / `.kanban-list[data-status="EN_CURSO"]`), no
`grillaAsigActivas`. Ese SELGRID es el panel "reemplazo" del modal `modal-iniciar` ("Iniciar tarea"),
que solo se muestra cuando el usuario logueado está por iniciar una tarea nueva teniendo ya otra
activa (`CONTROL_FORM_17042426`, clase `panel-aviso`) — no tiene relación con lo que un admin ve en
el tablero. Verificado en vivo: filtrando por responsable, `grillaAsigActivas` se repintaba vacío
correctamente (la intersección de la segunda iteración sí funcionaba), pero la columna kanban
EN_CURSO seguía mostrando sin cambios las tarjetas de descanso de otros desarrolladores, porque la
arma un loop distinto (líneas ~883-890 de `recargarTareas()`) que empuja a `listaGeneral` toda
entrada de descanso de `activas` (`GET_ACTUAL_HORARIOS_DES`) sin ningún filtro.

## Goals / Non-Goals

**Goals:**
- Cuando hay un "Desarrollador Responsable" filtrado, la columna kanban **EN_CURSO** (el panel "En
  curso" real) muestra únicamente las entradas activas cuyo `COD_ASIGNACION_JK3` también aparece en
  `listaGeneral` (la respuesta ya filtrada por `IN_COD_DESARROLLADOR_RESP` de
  `GET_ASIGNACION_DESARROLLADORES`).
- `window.tareasActivasLista`/`tareaActiva` y `grillaAsigActivas` (panel "reemplazo" del modal
  `modal-iniciar`) conservan la lista completa sin filtrar, para no afectar lógica de negocio que no
  tiene que ver con este panel (conteo de tarea única activa, selección de qué tarea reemplazar al
  iniciar una nueva).

**Non-Goals:**
- No se modifica `GET_ACTUAL_HORARIOS_DES` (ni se le agrega el parámetro `COD_DESARROLLADOR_RESP`) —
  fuera de alcance, ver proposal.md. Evita el riesgo ALTO de romper los 4 consumidores posicionales
  identificados en la iteración anterior de este change (`GET_ASIGNACION_DESARROLLADORES`,
  `GET_ASIGNACION_DES_ACTUAL`, `SET_ORDEN_KANBAN_ASIGNACION`, `SET_TAREA_HORARIOS_DESA`).
- No se toca `GET_ASIGNACION_DESARROLLADORES` ni el tablero kanban general — ya contempla el filtro
  por responsable correctamente, solo se reutiliza su resultado.
- No se filtra `grillaAsigActivas` por responsable — al no ser el panel "En curso" real, filtrarlo
  no tiene ningún efecto sobre el bug y además no tendría sentido semántico (ese panel es sobre la
  propia actividad del usuario logueado, no sobre lo que el admin está mirando en el tablero).

## Decisions

### Intersección en JS por `COD_ASIGNACION_JK3`, aplicada al loop que arma la columna EN_CURSO

En `recargarTareas()` (`eventos/170421183-FORM_SCRIPTS.js`), antes del loop que puebla `mapaActivas`
y empuja descansos a `listaGeneral`:

```js
const activasPanelEnCurso = codDesarrolladorRespFiltro
  ? activas.filter(a => listaGeneral.some(t => String(t.COD_ASIGNACION_JK3) === String(a.COD_ASIGNACION_JK3)))
  : activas;

activasPanelEnCurso.forEach(activa => {
  const claveActiva = claveTarea(activa);
  mapaActivas[claveActiva] = activa;
  if (activa.ES_DESCANSO === 1 || activa.ES_DESCANSO === true) {
    const existe = listaGeneral.some(t => claveTarea(t) === claveActiva);
    if (!existe) listaGeneral.push(activa);
  }
});
```

`activas` es la respuesta de `GET_ACTUAL_HORARIOS_DES` (ya filtrada por `COD_DESARROLLADOR` si
corresponde); `listaGeneral` es la respuesta de `GET_ASIGNACION_DESARROLLADORES`, invocada con
`IN_COD_DESARROLLADOR_RESP: codDesarrolladorRespFiltro` e `IN_COD_DESARROLLADOR:
codDesarrolladorFiltro` — por eso ya viene con ambos filtros aplicados server-side, y la
intersección por `COD_ASIGNACION_JK3` alcanza para producir el resultado correcto incluso con ambos
filtros a la vez (ver spec.md, "Ambos filtros de desarrollador aplicados simultáneamente"). Como
`mapaActivas`/el push a `listaGeneral` son los que después deciden qué tarjetas se renderizan en la
columna EN_CURSO (más abajo, `listaGeneral.forEach` las marca `ESTADO_ASIGNACION = 'EN_CURSO'` y las
appendea de inmediato al contenedor `#EN_CURSO`), filtrar `activasPanelEnCurso` acá alcanza para
corregir el panel real sin tocar el resto de `recargarTareas()`.

`grillaAsigActivas` vuelve a pintarse siempre con `activas` completo (sin filtro), igual que antes de
la segunda iteración — `window.tareasActivasLista`/`tareaActiva` siguen con `activas` sin filtrar
(resueltos en `recargarTareaEnCurso`, antes de este punto).

Alternativa descartada: agregar `COD_DESARROLLADOR_RESP` a `GET_ACTUAL_HORARIOS_DES` (la decisión de
la iteración anterior de este change) — se descartó porque agregar un parámetro de entrada a un
procedure invocado posicionalmente desde 4 consumidores es riesgo ALTO por definición, mientras que
la intersección en JS reutiliza una respuesta (`listaGeneral`) que `recargarTareas()` ya pide en la
misma función, sin tocar BD ni requerir confirmación/ejecución de ningún script.

## Risks / Trade-offs

El riesgo de la iteración anterior (romper los 4 consumidores posicionales de
`GET_ACTUAL_HORARIOS_DES` al agregarle un parámetro: `GET_ASIGNACION_DESARROLLADORES`,
`GET_ASIGNACION_DES_ACTUAL`, `SET_ORDEN_KANBAN_ASIGNACION`, `SET_TAREA_HORARIOS_DESA`) deja de
aplicar: no se modifica el procedure. No hay riesgo de BD en este change.

## Open Questions

Ninguna — el único punto ambiguo de la tarea original (alcance de la modificación de BD) ya quedó
resuelto definitivamente: fuera de alcance, resuelto 100% en JS (ver proposal.md). El error de
alcance de la segunda iteración (filtrar `grillaAsigActivas` en vez de la columna EN_CURSO) quedó
corregido y verificado en vivo (ver proposal.md - tercera corrección).
