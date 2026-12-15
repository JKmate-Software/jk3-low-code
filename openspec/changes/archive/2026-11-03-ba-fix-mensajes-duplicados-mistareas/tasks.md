## 1. Script de corrección del procedure

- [x] 1.1 Escribir el script `ALTER PROCEDURE PROC_GET_MENSAJES_ASIGNACION` (DDL completo, con el
  `JOIN` a `USUARIOS` corregido a `US.COD_USUARIO = M.COD_USUARIO`, ver `design.md` - Decisions) en
  `db-scripts/misTareas/pendientes/<AAAAMMDD>-fix-join-usuarios-mensajes-asignacion.sql` y verificar
  que el archivo existe con el DDL completo del procedure (no un diff parcial).
- [x] 1.2 Mostrarle el script al desarrollador y esperar su confirmación explícita antes de
  aplicarlo contra la base — no ejecutar `query_database` con este `ALTER PROCEDURE` sin esa
  confirmación.

## 2. Aplicación y verificación en base

- [x] 2.1 Una vez confirmado por el desarrollador, aplicar el script (vía `query_database` si el
  agente puede hacerlo, o esperar que el desarrollador confirme que lo aplicó manualmente) y mover
  el archivo de `db-scripts/misTareas/pendientes/` a `db-scripts/misTareas/aplicados/` con el mismo
  prefijo de fecha.
- [x] 2.2 Verificar con `query_database` que `PROC_GET_MENSAJES_ASIGNACION` ya no duplica mensajes
  para una asignación cuyo autor tenga más de un `COD_USUARIO` vinculado al mismo
  `COD_DESARROLLADOR` (ej. `COD_DESARROLLADOR = 100944`): cada combinación de `FECHA_HORA_CREO` +
  `MENSAJE` + `COD_USUARIO` debe aparecer una sola vez en el resultado.
- [x] 2.3 Verificar que no se perdieron mensajes legítimos: comparar la cantidad de filas devueltas
  por `PROC_GET_MENSAJES_ASIGNACION` antes y después del fix para una asignación con varios
  mensajes distintos, confirmando que solo desaparecen las filas duplicadas (mismo
  `FECHA_HORA_CREO`/`MENSAJE`/`COD_USUARIO`) y ninguna otra.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Agregar un caso en `playwright/specs/misTareas.spec.js` que abra el modal de detalle de
  una tarea con mensajes existentes en el hilo de chat y verifique que no hay dos mensajes
  consecutivos con el mismo texto y el mismo timestamp visible (cubre la Scenario "Desarrollador con
  dos usuarios vinculados" de `specs/misTareas/mensajes-sin-duplicados/spec.md`).
- [x] 3.2 Si existe o se puede agregar un caso equivalente para `abm/Mensajes_Asignacion` (segundo
  consumidor detectado en `proposal.md` - Impact), sumarlo al spec Playwright correspondiente de ese
  formulario; si no hay spec Playwright de ese formulario, dejarlo como verificación manual (ver
  4.1) en vez de crear cobertura nueva fuera de alcance.

## 4. Verificación manual

- [x] 4.1 Confirmar manualmente en `abm/Mensajes_Asignacion` (con una captura o descripción
  explícita de lo visto) que el hilo de mensajes de una asignación con el `COD_DESARROLLADOR` de
  prueba (100944) ya no muestra el mensaje duplicado, dado que este formulario no tiene spec
  Playwright propio en este change.
