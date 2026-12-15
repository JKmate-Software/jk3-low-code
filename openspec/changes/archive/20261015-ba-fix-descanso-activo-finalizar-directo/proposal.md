**Tarea JKmate:** #6240 -- Bug: tarea de descanso activa desaparece al arrastrar otra tarea directo a columna terminal en misTareas

## Why

En el tablero de `170421183-misTareas`, arrastrar una tarea que no está en `EN_CURSO` directo a una
columna terminal (modo `modoFinalizarDirecto`) cierra como efecto colateral la tarea de descanso
activa del desarrollador, sin que nada la reemplace. El desarrollador termina sin ninguna
tarea/descanso activo, violando la invariante "siempre debe haber una tarea activa" que ya se protege
en otros caminos del mismo tablero (`misTareas/forzar-descanso-al-finalizar-unica-tarea`,
`misTareas/bloqueo-mover-descanso-activo`), pero no en este.

**Revisión post-implementación (verificado contra la instancia real):** el enfoque original de este
change (mostrar el selector "Motivo de pausa" y reusar `SET_DESCANSO_HORARIOS_DESA` con
`COD_ASIGNACION_JK3_PAUSA`, igual que CASO 1) evita el "cero tareas activas", pero el desarrollador
pierde el timer del descanso que ya tenía corriendo: `SET_DESCANSO_HORARIOS_DESA` siempre inserta una
fila *nueva* en `HORARIOS_DESARROLLADORES` con `HORARIO_INICIO = current_timestamp`, aunque
`COD_ASIGNACION_JK3_PAUSA` sea la misma tarea de descanso que ya estaba activa -- y el timer visible
en la card (`actualizarTimerDisplays()`, `FORM_SCRIPTS.js:1559`) se calcula desde ese campo. Pedirle
al desarrollador que vuelva a elegir manualmente la misma tarea de descanso no resuelve nada: el
timer se reinicia igual. El fix real tiene que evitar que el descanso activo se toque, no reemplazarlo
por una selección (automática o manual).

## What Changes

- Nuevo parámetro `IN_PRESERVAR_DESCANSO_ACTIVO SMALLINT` (default `0`, no rompe callers existentes)
  en el stored procedure `SET_TAREA_HORARIOS_DESA`: en `1`, omite por completo el bloque que hoy
  cierra incondicionalmente cualquier horario de descanso activo del desarrollador antes de insertar
  el horario de la tarea indicada por `COD_ASIGNACION_JK3`.
- `eventos/170421183-17042411-CONTROL_FORM_17042411_CLICK.js`, rama `modoFinalizarDirecto`: el
  llamado a `SET_TAREA_HORARIOS_DESA` pasa `IN_PRESERVAR_DESCANSO_ACTIVO: 1`. Con el descanso activo
  nunca cerrado, el chequeo "no duplicar" que ya tiene `SET_DESCANSO_HORARIOS_DESA` (`ESTA_DESCANSO`)
  sigue viendo ese mismo horario abierto y no inserta ningún reemplazo -- sin necesidad de que el
  frontend envíe `COD_ASIGNACION_JK3_PAUSA` en este camino.
- `eventos/170421183-17042406-CONTROL_FORM_17042406_CLICK.js` ("Iniciar tarea"): pasa
  `IN_PRESERVAR_DESCANSO_ACTIVO: 0` explícito en su propio llamado a `SET_TAREA_HORARIOS_DESA` --
  sin cambio de comportamiento (ahí sí es un cambio real de foco del desarrollador, el descanso debe
  seguir cerrándose).
- `FORM_SCRIPTS.js`, bloque CASO 3 (`modoFinalizarDirecto`): recalcula `hayDescansoActivo`
  client-side (sobre `window.tareasMap`, sin query nuevo) y condiciona `requiereSeleccionDescanso` a
  ese valor invertido -- `false` (selector oculto) cuando sí hay descanso activo, el descanso queda
  intacto; `true` (selector obligatorio, fallback) solo en el caso anómalo sin ninguna tarea de
  descanso activa, para no dejar al desarrollador sin ninguna tarea/descanso activo en silencio.
- `SET_DESCANSO_HORARIOS_DESA`: sin cambios -- su propio chequeo `ESTA_DESCANSO` ya cubre el caso
  gracias al fix de arriba.
- Sin cambios al bloqueo ya correcto de arrastrar la propia tarjeta de descanso fuera de `EN_CURSO`
  (`misTareas/bloqueo-mover-descanso-activo`), ni al flujo normal `EN_CURSO` -> otra columna
  (`misTareas/forzar-descanso-al-finalizar-unica-tarea`).

## Capabilities

### New Capabilities
- `misTareas/preservar-descanso-activo-finalizar-directo`: garantiza que `modoFinalizarDirecto`
  (arrastrar una tarea ajena a `EN_CURSO` directo a una columna terminal) nunca cierre ni reemplace
  la tarea de descanso activa del desarrollador -- la deja exactamente como estaba, timer incluido --
  y que, en el caso anómalo de no tener ninguna tarea de descanso activa, obligue a elegir un motivo
  de pausa en vez de dejarlo sin ninguna tarea/descanso activo.

### Modified Capabilities
(ninguna -- las capabilities existentes de `misTareas` cubren otros disparadores del tablero y no
cambian de comportamiento con este change)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`, bloque "CASO 3:
    MOVIMIENTO ENTRE OTRAS COLUMNAS" (~línea 1346-1388): recalcular `hayDescansoActivo` sobre
    `window.tareasMap` y setear `requiereSeleccionDescanso = !hayDescansoActivo;` -- mostrar/ocultar
    el selector según ese valor (ver Decisión 4 de `design.md`), en vez del valor fijo `false`.
  - `eventos/170421183-17042411-CONTROL_FORM_17042411_CLICK.js`: agregar
    `IN_PRESERVAR_DESCANSO_ACTIVO: 1` al payload de `SET_TAREA_HORARIOS_DESA` en la rama
    `modoFinalizarDirecto`.
  - `eventos/170421183-17042406-CONTROL_FORM_17042406_CLICK.js`: agregar
    `IN_PRESERVAR_DESCANSO_ACTIVO: 0` al payload de `SET_TAREA_HORARIOS_DESA`.
- **Tools MCP**: ninguna -- no se crean/modifican controles, columnas de grilla ni webservices (el
  webservice `SET_TAREA_HORARIOS_DESA` ya existe con sus parámetros auto-generados desde el
  procedure; agregar un parámetro nuevo al procedure no requiere tocar su definición de webservice,
  solo recompilar el formulario después del `ALTER PROCEDURE`).
- **Cambios de BD**: **sí** -- `ALTER PROCEDURE SET_TAREA_HORARIOS_DESA` (nuevo parámetro
  `IN_PRESERVAR_DESCANSO_ACTIVO`, con default `0` para no romper ningún caller existente). Script en
  `db-scripts/misTareas/pendientes/`, requiere confirmación explícita del desarrollador antes de
  ejecutarse.
- **Dependencias**: sin cambios en `dependencias/dependencias.json` -- no se agregan webservices,
  browsers ni reportes nuevos al formulario.
