## Context

`PROC_GET_BACKLOG_DASH_X_DES` hoy devuelve `PENDIENTE_POR_INICIAR`, `INICIADO`, `REABIERTA` y
`TOTAL_TAREAS` (contando todo lo que no es `FINALIZADA`/`FINALIZA DESARROLLO`), filtrando
`ASIGNACION_JK3.COD_DESARROLLADOR_RESP`. No existe ningún estado `ESTADO_ASIGNACION = 'EN CURSO'`
en `ASIGNACION_JK3` (valores reales: `POR INICIAR`, `INICIADA`, `REABIERTO`, `FINALIZADA`,
`FINALIZA DESARROLLO`, `ARCHIVADO`). "En curso" es una dimensión aparte: una tarea está "en curso"
cuando tiene un registro abierto (`HORARIO_FIN IS NULL`) en `HORARIOS_DESARROLLADORES` — mismo
criterio que usan `GET_ACTUAL_HORARIOS_DES` y `GET_ASIGNACION_DESARROLLADORES` (join contra
`GET_ACTUAL_HORARIOS_DES` para marcar `ES_ACTUAL`). Ver proposal.md - Why.

## Goals / Non-Goals

**Goals:**
- `PROC_GET_BACKLOG_DASH_X_DES` devuelve una columna `EN_CURSO` con la cantidad de asignaciones del
  desarrollador con un registro abierto en `HORARIOS_DESARROLLADORES`.
- `TOTAL_TAREAS` suma las 4 categorías (pendiente por iniciar + iniciado + reabierta + en curso),
  aceptando que una tarea puede contarse en dos categorías simultáneamente si su `ESTADO_ASIGNACION`
  es `INICIADA`/`REABIERTO` y además tiene un horario abierto ahora mismo (son dimensiones distintas,
  no mutuamente excluyentes) — igual que pide el header del panel.
- El JS del panel usa el texto "`N` tareas - `X` en curso" en vez de "límite de 4 en curso".

**Non-Goals:**
- No se agrega ninguna stat-card nueva para "en curso" — solo aparece en el texto auxiliar.
- No se modifica `GET_ACTUAL_HORARIOS_DES` ni `GET_ASIGNACION_DESARROLLADORES` — solo se reutiliza el
  mismo criterio de "horario abierto" dentro de `PROC_GET_BACKLOG_DASH_X_DES`.

**Ampliación de alcance confirmada durante el apply:** el criterio original de `TOTAL_TAREAS`
(`COUNT(ESTADO_ASIGNACION NOT IN ('FINALIZADA', 'FINALIZA DESARROLLO'))`) ya incluía, desde antes de
este change, cualquier `ESTADO_ASIGNACION` sin stat-card propia (p. ej. `ARCHIVADO`), inflando el
total con asignaciones que no aparecen en ninguna parte visible del panel. El desarrollador confirmó
en vivo (con un caso real: 63 pendiente + 4 iniciado + 1 reabierta + 1 en curso = 69, pero el total
mostrado daba 79) que `TOTAL_TAREAS` debe ser exactamente la suma de las 4 categorías visibles, sin
`ARCHIVADO` ni ningún otro estado.

## Decisions

- **Cálculo de `EN_CURSO` dentro del mismo `SELECT` agregado de `PROC_GET_BACKLOG_DASH_X_DES`**, con
  un `COUNT` sobre `EXISTS (SELECT 1 FROM HORARIOS_DESARROLLADORES H WHERE H.COD_ASIGNACION_JK3 =
  A.COD_ASIGNACION_JK3 AND H.COD_DESARROLLADOR = :P_COD_DESARROLLADOR AND H.HORARIO_FIN IS NULL)`, en
  vez de invocar `GET_ACTUAL_HORARIOS_DES` desde adentro del procedure. Alternativa descartada:
  llamar a `GET_ACTUAL_HORARIOS_DES` como subselect — es un procedure que devuelve filas (`SUSPEND`),
  más costoso de anidar dentro de un `SELECT ... INTO` agregado que un `EXISTS` directo contra la
  misma tabla que ya consulta ese procedure.
- **No deduplicar entre categorías**: `TOTAL_TAREAS` seguirá pudiendo superar la cantidad real de
  filas distintas en `ASIGNACION_JK3` si una tarea cuenta en dos categorías (p. ej. `INICIADA` +
  horario abierto). Se eligió así porque el propio pedido del usuario fija el formato del header
  como "`N` tareas - `X` en curso" sin pedir exclusión mutua, y agregar esa exclusión no estaba en el
  alcance confirmado.

## Risks / Trade-offs

- [Un desarrollador con una tarea `INICIADA` y horario abierto ve "en curso" sumado dos veces en el
  total `N`] → Mitigación: ninguna por ahora — comportamiento aceptado explícitamente por el usuario;
  si surge como problema real, es un change posterior.
