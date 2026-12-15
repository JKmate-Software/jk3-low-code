**Tarea JKmate:** #6231 — Panel "En curso" de misTareas no respeta el filtro Desarrollador Responsable

## Why

En `abm/misTareas`, cuando un administrador filtra el tablero por "Desarrollador Responsable", el
panel "En curso" sigue mostrando la tarea activa de todos los desarrolladores en lugar de limitarse
al responsable filtrado — rompe la utilidad del filtro para ese panel puntual.

- **Corrección sobre la tarea original**: la tarea #6231 asumía que `GET_ACTUAL_HORARIOS_DES` ya
  soportaba filtrar por responsable igual que `GET_ASIGNACION_DESARROLLADORES` (parámetro
  `IN_COD_DESARROLLADOR_RESP`), y marcaba modificar ese procedure como **Fuera de alcance**. Al
  revisar el DDL real se confirmó que `GET_ACTUAL_HORARIOS_DES` solo acepta `COD_DESARROLLADOR`
  (filtra `HORARIOS_DESARROLLADORES.COD_DESARROLLADOR`, quién está físicamente trabajando ahora) y
  no tiene ningún join ni parámetro sobre `ASIGNACION_JK3.COD_DESARROLLADOR_RESP`.
- **Segunda corrección (2026-10-06)**: modificar `GET_ACTUAL_HORARIOS_DES` vuelve a quedar **fuera
  de alcance**. En vez de agregarle un parámetro nuevo (riesgo ALTO: rompía los 4 consumidores
  posicionales identificados en la iteración anterior de este change), el filtro por responsable se
  resuelve 100% en JS: `recargarTareas()` ya recibe de `GET_ASIGNACION_DESARROLLADORES` la lista
  general filtrada por `IN_COD_DESARROLLADOR_RESP`, y usa esa lista para recortar, por intersección
  de `COD_ASIGNACION_JK3`, qué filas de `GET_ACTUAL_HORARIOS_DES` se pintan en el panel "En curso"
  — sin tocar el procedure ni la BD.
- **Tercera corrección (2026-10-06, verificada en vivo contra DESARROLLO)**: la intersección de la
  segunda corrección se había aplicado sobre el control equivocado. `grillaAsigActivas` **no es** el
  panel "En curso" que describe la tarea #6231 — es el SELGRID del panel "reemplazo" del modal
  `modal-iniciar` ("Iniciar tarea"), que solo se muestra cuando el usuario logueado está por iniciar
  una tarea nueva teniendo ya otra activa; no tiene relación con lo que ve un admin en el tablero. El
  panel "En curso" real es la **columna kanban EN_CURSO** (`#EN_CURSO` /
  `.kanban-list[data-status="EN_CURSO"]`), armada en el mismo `recargarTareas()` pero más abajo
  (líneas ~883-933 antes de esta corrección): ahí hay un loop que empuja a `listaGeneral` toda
  entrada de descanso de `GET_ACTUAL_HORARIOS_DES` (`activas`) sin filtrar, y ese loop nunca había
  sido tocado. Reproducido en vivo (filtrando por responsable, la columna seguía mostrando los
  descansos de otros desarrolladores) y corregido: ese loop ahora usa el mismo subconjunto
  intersectado por responsable antes de poblar `listaGeneral`/`mapaActivas`. Ver design.md.

## What Changes

- `recargarTareas()` (`eventos/170421183-FORM_SCRIPTS.js`) calcula `activasPanelEnCurso`: cuando hay
  un "Desarrollador Responsable" filtrado, intersecta la lista de tareas activas
  (`GET_ACTUAL_HORARIOS_DES`) contra los `COD_ASIGNACION_JK3` presentes en `listaGeneral`
  (`GET_ASIGNACION_DESARROLLADORES`, que sí filtra por `IN_COD_DESARROLLADOR_RESP`). Ese subconjunto
  alimenta `mapaActivas` y el push de entradas de descanso a `listaGeneral`, que es lo que
  efectivamente arma las tarjetas de la columna kanban **EN_CURSO** (el panel "En curso" real).
- `grillaAsigActivas` (panel "reemplazo" del modal `modal-iniciar`, sin relación con el ticket) vuelve
  a pintarse siempre con la lista completa sin filtrar, como antes de la segunda corrección.
- `window.tareasActivasLista`/`tareaActiva` (usados por lógica de negocio ajena a este panel: conteo
  de "única tarea activa" para forzar selección de descanso) quedan con la lista COMPLETA sin
  filtrar — el filtro de visualización del admin no debe afectarlos.
- El filtro "Desarrollador" (`codDesarrolladorFiltro`) no cambia su comportamiento actual (sigue
  yendo como parámetro `COD_DESARROLLADOR` a `GET_ACTUAL_HORARIOS_DES`).
- Sin ningún filtro de desarrollador aplicado, el panel "En curso" sigue trayendo todas las entradas
  activas, igual que hoy.
- Con ambos filtros ("Desarrollador" y "Desarrollador Responsable") aplicados a la vez, el resultado
  es la intersección de ambos (ver `design.md`/`spec.md`).

## Capabilities

### New Capabilities
- `misTareas/panel-en-curso-filtro-responsable`: el panel "En curso" del tablero de
  `abm/misTareas` respeta el filtro "Desarrollador Responsable" seleccionado en el panel de filtros,
  sin alterar el comportamiento del filtro "Desarrollador" ya existente.

### Modified Capabilities
(ninguna — `misTareas/filtro-desarrollador-admin` ya cubre el filtro "Desarrollador" sobre el
tablero kanban general y no se modifica; este change agrega comportamiento nuevo sobre un panel
distinto, "En curso", que hoy no tiene spec propia)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`,
  función `recargarTareas()` (línea ~823-895). Usa la variable ya existente
  `codDesarrolladorRespFiltro` (declarada ~línea 8, actualizada ~línea 122) para decidir si aplica la
  intersección sobre `activasPanelEnCurso` (la que arma la columna kanban EN_CURSO), no sobre
  `grillaAsigActivas`.
- **Tools MCP para el cambio estructural**: ninguna — es edición de un evento `.js` ya existente, se
  edita directo el archivo en `eventos/` según `AGENTS.md` del formulario. Igual requiere
  `compilar_y_previsualizar` después del cambio.
- **Cambios de BD**: ninguno — `GET_ACTUAL_HORARIOS_DES` no se modifica, queda fuera de alcance (ver
  "Why" — segunda corrección).
- **Dependencias nuevas**: ninguna — `GET_ACTUAL_HORARIOS_DES` y `GET_ASIGNACION_DESARROLLADORES` ya
  están declarados en `dependencias/dependencias.json` del formulario y ya se invocan ambos desde
  `recargarTareas()`.
