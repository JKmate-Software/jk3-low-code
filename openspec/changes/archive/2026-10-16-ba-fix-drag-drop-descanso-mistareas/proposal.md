**Tarea JKmate:** #6341 -- Corregir finalización de tareas por drag & drop cuando la tarea en curso es de descanso (abm/misTareas)

## Why

El change `ba-fix-descanso-activo-finalizar-directo` (tarea #6240, archivado 2026-10-15) se dio por
resuelto, pero el bug sigue presente: al arrastrar una tarea ajena a `EN_CURSO` directo a una columna
terminal (`modoFinalizarDirecto`) con un descanso activo, ese descanso se sigue cerrando como efecto
colateral.

Diagnóstico confirmado con datos reales (ver `design.md`): el SP `SET_TAREA_HORARIOS_DESA` y el JS de
`170421183-17042411-CONTROL_FORM_17042411_CLICK.js` ya están bien -- el frontend calcula correctamente
`IN_PRESERVAR_DESCANSO_ACTIVO` y lo manda en el payload (confirmado vía Network tab: `1`). El problema
es que `WebserviceJKMT.Ejecutar('SET_TAREA_HORARIOS_DESA', ...)` resuelve en runtime al webservice
**viejo** `COD_METODO_WEBSERVICE 1600147` (9 parámetros, sin `IN_PRESERVAR_DESCANSO_ACTIVO`) en vez del
`1707766` que el change anterior creó con el parámetro agregado -- confirmado con un ALTER de
diagnóstico temporal que hizo que el procedure devolviera el valor realmente recibido: con `1` enviado
por el frontend, el procedure recibía `0`. `1600147` es un webservice compartido con otro formulario
(`abm/control_horarios_desarrolladores`, confirmado vía `JKMT_DONDE_SE_USA`), por eso el change anterior
no lo tocó y en su lugar generó uno nuevo -- que terminó siendo un duplicado nunca usado en la práctica.

## What Changes

- Agregar el parámetro `IN_PRESERVAR_DESCANSO_ACTIVO` (Smallint) al webservice `SET_TAREA_HORARIOS_DESA`
  **`COD_METODO_WEBSERVICE 1600147`** (el que realmente se ejecuta en runtime para ambos formularios
  que lo usan), actualizando su SSQL para incluir `@IN_PRESERVAR_DESCANSO_ACTIVO` como 10mo parámetro
  posicional, igual que ya tiene el procedure.
- Recompilar `abm/misTareas` (170421183) y `abm/control_horarios_desarrolladores` (1600113926), únicos
  dos formularios que invocan este webservice por nombre (`JKMT_DONDE_SE_USA`).
- Resolver el webservice duplicado `COD_METODO_WEBSERVICE 1707766` ("Autogenerado desde stored
  procedure", creado por el change anterior, nunca efectivamente usado en runtime): deslinkearlo de
  `abm/misTareas` y eliminarlo, para que no quede un segundo objeto con el mismo nombre confundiendo
  futuros diagnósticos.
- Sin cambios al stored procedure `SET_TAREA_HORARIOS_DESA` (su lógica de preservación ya es correcta)
  ni al JS de `misTareas` (ya manda el parámetro correctamente) -- el bug es exclusivamente de wiring
  del webservice.

## Capabilities

### Modified Capabilities
- `misTareas/preservar-descanso-activo-finalizar-directo`: agrega el requisito de que el webservice JK3
  que expone `SET_TAREA_HORARIOS_DESA` debe incluir `IN_PRESERVAR_DESCANSO_ACTIVO` en su propia
  definición (no solo el procedure) -- la ausencia de este requisito fue la causa de que el change
  original (#6240) se diera por resuelto sin estarlo.

## Impact

- **Código/formulario afectado**: ninguno (no hay cambios de JS ni de SP) -- el cambio es 100%
  metadata de JK3 (definición del webservice).
- **Tools MCP**: `modificar_webservice` (actualizar SSQL de `1600147` agregando
  `@IN_PRESERVAR_DESCANSO_ACTIVO`), `agregar_parametro_webservice` (registrar el parámetro
  `IN_PRESERVAR_DESCANSO_ACTIVO`, tipo Smallint, en `1600147`), tool de desvinculación de webservice de
  `abm/misTareas` para `1707766` (ver `dependencias/dependencias.json` de `misTareas`) y eliminación del
  webservice `1707766` si la plataforma expone una tool para eso (si no, dejarlo desvinculado y sin uso
  explícitamente documentado). `compilar_y_previsualizar` para `170421183` (misTareas) y `1600113926`
  (control_horarios_desarrolladores) después del cambio.
- **Cambios de BD**: ninguno -- no se toca ningún stored procedure, tabla, vista, trigger ni índice;
  todo el cambio es sobre la definición del webservice (METODOS_WEBSERVICES / sus parámetros), que se
  gestiona con tools MCP, no con scripts en `db-scripts/`.
- **Dependencias**: `abm/misTareas` pierde el link al webservice duplicado `1707766` en
  `dependencias/dependencias.json` (sin agregar ninguno nuevo, ya estaba linkeado a `1600147`
  implícitamente vía resolución por nombre, aunque no figurara explícito -- verificar y agregar el link
  explícito a `1600147` si el esquema de dependencias lo requiere).
- **Impacto en `abm/control_horarios_desarrolladores`**: riesgo **BAJO** -- se agrega un parámetro de
  entrada con default `0` que preserva el comportamiento actual para cualquier caller que no lo pase
  explícitamente (este formulario no necesita preservar ningún descanso, sigue sin pasar el parámetro
  y mantiene su comportamiento de siempre cerrar el descanso activo). Ver `JKMT_DONDE_SE_USA` en
  `design.md`.
