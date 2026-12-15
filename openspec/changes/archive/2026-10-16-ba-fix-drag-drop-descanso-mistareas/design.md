## Context

Ver `proposal.md` - Why para la motivación completa. Resumen técnico de lo verificado en vivo contra
la instancia `DESARROLLO`:

- Existen **dos** webservices JK3 con el nombre `SET_TAREA_HORARIOS_DESA`:
  - `COD_METODO_WEBSERVICE 1600147` (tipo `DATASET_SQL`, categoría 200, 9 parámetros, **sin**
    `IN_PRESERVAR_DESCANSO_ACTIVO`). `abm/misTareas` no lo tiene en su `dependencias.json`, pero es el
    que **realmente se ejecuta en runtime**: `consultar_webservice_por_nombre('SET_TAREA_HORARIOS_DESA')`
    -- la misma resolución por nombre que usa la plataforma al procesar
    `WebserviceJKMT.Ejecutar('SET_TAREA_HORARIOS_DESA', ...)` -- devuelve este objeto.
  - `COD_METODO_WEBSERVICE 1707766` (tipo `DATASET_PROCEDURE`, categoría 1000, "Autogenerado desde
    stored procedure", 10 parámetros, **con** `IN_PRESERVAR_DESCANSO_ACTIVO`). Está linkeado en
    `dependencias/dependencias.json` de `abm/misTareas`, pero nunca se invoca en la práctica.
- `JKMT_DONDE_SE_USA(NULL, 'SET_TAREA_HORARIOS_DESA', NULL, NULL)` confirma dos consumidores del
  nombre: `abm/misTareas` (`FORM_ONLOAD`, `FORM_SCRIPTS`) y `abm/control_horarios_desarrolladores`
  (`FORM_SCRIPTS`).
- Diagnóstico decisivo: se alteró temporalmente `SET_TAREA_HORARIOS_DESA` (el stored procedure) para
  que `MENSAJE` devolviera el valor crudo recibido de `IN_PRESERVAR_DESCANSO_ACTIVO`. Con el payload de
  red confirmado en `1` (capturado del Network tab real), el procedure reportó haber recibido `0`. Esto
  descarta cualquier bug en el frontend o en el stored procedure -- el valor se pierde específicamente
  en la resolución/ejecución del webservice. El ALTER de diagnóstico ya fue revertido
  (`db-scripts/misTareas/aplicados/20261015-revertir-diagnostico-preservar-descanso.sql`).

## Goals / Non-Goals

**Goals:**
- Que `IN_PRESERVAR_DESCANSO_ACTIVO` llegue efectivamente al procedure cuando
  `modoFinalizarDirecto` lo manda en `1`.
- No introducir una segunda fuente de verdad: un solo webservice `SET_TAREA_HORARIOS_DESA`, el que ya
  usan ambos formularios.
- No regresionar `abm/control_horarios_desarrolladores`.

**Non-Goals:**
- No se reabre ni se cambia la lógica del stored procedure `SET_TAREA_HORARIOS_DESA` (ya es correcta).
- No se cambia el JS de `abm/misTareas` (ya manda el parámetro correctamente).
- No se audita ni se corrige acá el mecanismo general de resolución de webservices duplicados por
  nombre en la plataforma JK3 (posible mejora de la plataforma, fuera de alcance de este change
  puntual).

## Decisions

**Decisión 1 -- Modificar `1600147`, no promover `1707766`.** El webservice realmente invocado en
runtime es `1600147` (confirmado por `consultar_webservice_por_nombre`), así que ahí hay que agregar el
parámetro. Alternativa descartada: intentar que la plataforma empiece a resolver `1707766` en su lugar
-- no hay ninguna tool MCP para cambiar qué objeto gana la resolución por nombre quando hay duplicados,
y sería un cambio de comportamiento de plataforma fuera de alcance.

**Decisión 2 -- Eliminar/deslinkear `1707766` en vez de dejarlo huérfano.** Dejarlo vivo sin uso es la
causa exacta de la confusión que hizo que el change anterior (#6240) se diera por resuelto sin estarlo:
alguien (agente o humano) puede volver a mirarlo, ver que "tiene el parámetro", y asumir que es el que
se ejecuta. Se lo deslinkea de `abm/misTareas` y se elimina si la plataforma lo permite vía MCP; si no
hay tool de borrado, se documenta explícitamente como huérfano sin uso en el `tasks.md`/commit, para
que quede trazable.

**Decisión 3 -- Parámetro con default `0`, agregado al final.** Mismo criterio que ya se usó para el
stored procedure: `IN_PRESERVAR_DESCANSO_ACTIVO SMALLINT` con default `0`, como último parámetro de
`1600147`. Esto no rompe a `abm/control_horarios_desarrolladores`, que sigue sin pasarlo y mantiene su
comportamiento actual (cierre incondicional del descanso activo).

## Risks / Trade-offs

- [Riesgo] `abm/control_horarios_desarrolladores` también invoca este webservice -- cualquier error al
  editar la definición de `1600147` lo afecta también. → Mitigación: el cambio es aditivo (un parámetro
  nuevo con default, sin tocar los 9 existentes ni su orden), y se recompila también ese formulario
  después del cambio para confirmar que sigue funcionando (`JKMT_DONDE_SE_USA` lo marca como riesgo
  BAJO: agregar parámetro de entrada con default no cambia la firma para callers existentes).
- [Riesgo] Eliminar `1707766` podría fallar si alguna otra referencia no detectada por
  `JKMT_DONDE_SE_USA` (búsqueda por texto, no dependencia estructural garantizada) lo usa. → Mitigación:
  antes de eliminar, confirmar en `tasks.md` que `listar_webservices_del_formulario` para
  `abm/misTareas` después de deslinkearlo no lo muestra, y que no aparece linkeado a ningún otro
  formulario (`listar_webservices` con filtro `SET_TAREA_HORARIOS_DESA` o similar) antes del borrado
  definitivo.

## Migration Plan

1. Agregar el parámetro a `1600147` (`modificar_webservice` + `agregar_parametro_webservice`).
2. Recompilar `abm/misTareas` (170421183) y `abm/control_horarios_desarrolladores` (1600113926).
3. Validar en vivo: reproducir el drag con descanso activo en `abm/misTareas` y confirmar (vía
   `query_database`, solo lectura) que el horario de descanso NO se cierra.
4. Deslinkear `1707766` de `abm/misTareas` y eliminarlo (o documentarlo como huérfano si no se puede
   borrar).

**Rollback**: si algo falla, el parámetro agregado tiene default `0` -- quitarlo de `1600147` (volver
su SSQL/parámetros al estado de 9 parámetros) revierte al comportamiento previo a este change sin
afectar a `abm/control_horarios_desarrolladores`. No hay cambios de datos que revertir.
