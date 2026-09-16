## Context

Ver `proposal.md` - Why. Puntos de partida técnicos relevantes:

- `Cb_Usuario` (`COD_PROCESO_SISTEMA_CONTROL` 111121572) es hoy `COD_TIPO_CONTROL` 15 (SELECT
  estático), poblado en `onLoad`/`CargarUsuarios()` con tres llamadas a webservice.
- `PROC_GET_USUARIOS_ACTIVOS` y `PROC_GET_CONSULTA_CAJA` no se tocan (11 consumidores del primero,
  ver `proposal.md` - Impact).
- El límite de identificador de Firebird 3 es 31 caracteres. `PROC_GET_USUARIOS_CONSULTA_CAJA` mide
  exactamente 31 — al límite, sin margen para sufijos.

## Goals / Non-Goals

**Goals:**
- Un único SP nuevo resuelve lista de usuarios + permiso `VER_TODAS_CAJAS`, reemplazando las tres
  llamadas actuales por una sola.
- `Cb_Usuario` pasa a SELECT AJAX sin perder ninguna de sus reglas de habilitado/deshabilitado ni
  de preselección del usuario propio.

**Non-Goals:**
- No se optimiza ni refactoriza `PROC_GET_USUARIOS_ACTIVOS`/`PROC_GET_CONSULTA_CAJA` (ver
  `proposal.md` - Fuera de alcance original de la tarea).
- No se cambia la regla de negocio del permiso (sigue siendo OR entre los dos códigos de usuario).
- No se evalúa deslinkear los webservices actuales de `PROC_GET_USUARIOS_ACTIVOS`/
  `PROC_GET_USUARIO_X_COD` del formulario en este change — queda anotado como decisión a tomar
  al implementar (ver Open Questions).

## Decisions

### El SP nuevo es `PROC_GET_` (consulta), no `PROC_LIST_`
`PROC_GET_USUARIOS_CONSULTA_CAJA` devuelve un conjunto de filas parametrizado, lo que a primera
vista sugeriría `PROC_LIST_` ("listado/búsqueda" según `firebird-conventions`). Se descarta:
`PROC_LIST_USUARIOS_CONSULTA_CAJA` mide 32 caracteres, por encima del límite de 31 de Firebird 3.
`PROC_GET_USUARIOS_CONSULTA_CAJA` mide exactamente 31 y es el nombre que ya trae la tarea de
origen — se mantiene tal cual.

### Sin contrato RESULTADO/MENSAJE_ERROR
El SP se usa como dataset de un SELECT AJAX (`DATASET: SELECT * FROM
PROC_GET_USUARIOS_CONSULTA_CAJA(...)`), igual que hoy `PROC_GET_USUARIOS_ACTIVOS`: el resultado
tabular se consume directo como filas del combo, no como respuesta de una acción. Agregar
`RESULTADO`/`MENSAJE_ERROR` como columnas del SELECT rompería ese consumo (quedarían como
columnas espurias en cada fila). Se mantiene el mismo patrón que el SP que reemplaza: un SP de
solo lectura sin ese contrato, sin casos de error de negocio que señalizar (no hay validación de
parámetros que pueda fallar - los códigos de usuario llegan resueltos por el propio JK3).

### Un solo SP resuelve lista + permiso, en vez de mantener separado
Alternativa considerada: mantener `PROC_GET_USUARIO_X_COD` para el permiso y solo modificar
`PROC_GET_USUARIOS_ACTIVOS`-equivalente para la lista. Se descarta porque duplicaría la resolución
del OR de permiso en JS (hoy ya vive ahí, es justamente lo que se busca eliminar) y mantendría las
tres llamadas. Concentrar todo en un SP nuevo cumple el objetivo explícito de la tarea de origen
("CargarUsuarios() hace una sola llamada al backend") y evita tocar `PROC_GET_USUARIOS_ACTIVOS`.

### Webservice nuevo con el mismo nombre que el SP
Según `jk3-javascript-conventions`, un webservice no lleva prefijo: se llama igual que el SP que
expone. El webservice nuevo es `PROC_GET_USUARIOS_CONSULTA_CAJA`, dado de alta con
`crear_webservice_desde_procedure` (idempotente, linkea al formulario en la misma llamada).

### Modificar Cb_Usuario in-place, no recrear
`modificar_control` sobre el `COD_PROCESO_SISTEMA_CONTROL` existente (111121572), cambiando
`COD_TIPO_CONTROL` 15 → 17 y el `DATASET`, en vez de `eliminar_control` + `crear_control`. Conserva
el ID interno y evita relinkear cualquier referencia externa a ese control. Riesgo: no hay
confirmación previa de que ADA acepte cambiar `COD_TIPO_CONTROL` de un control existente vía MCP.
Se verifica en la primera llamada de implementación; si ADA la ignora silenciosamente (el cambio no
se refleja tras `compilar_y_previsualizar`), el fallback documentado es eliminar y recrear el
control con el mismo nombre técnico.

## Risks / Trade-offs

- [`modificar_control` podría no soportar cambiar `COD_TIPO_CONTROL`] → Verificar con una lectura
  fresca de `form.json` tras el primer `compilar_y_previsualizar` de implementación; fallback a
  eliminar+recrear si no tomó el cambio.
- [Los webservices actuales que resuelven `PROC_GET_USUARIOS_ACTIVOS`/`PROC_GET_USUARIO_X_COD` para
  este formulario quedan sin uso en `ConsultaCaja` tras el cambio, pero no se deslinkean en este
  change] → Sin impacto funcional (dependencia no usada no es un error), pero puede confundir en
  una futura lectura de `dependencias/dependencias.json`. Ver Open Questions.
- [`LONGITUD` de `Cb_Usuario` vale 0 hoy; un SELECT AJAX sin máximo de opciones podría traer
  resultados sin acotar en una empresa con muchos usuarios] → Definir un valor razonable (ej. 20-50)
  al implementar, siguiendo el mismo criterio que otros SELECT AJAX ya existentes en el repo.

## Open Questions

- ¿Se deslinkean del formulario los webservices de `PROC_GET_USUARIOS_ACTIVOS`/
  `PROC_GET_USUARIO_X_COD` una vez que `ConsultaCaja` deja de usarlos, o se dejan declarados por si
  alguna otra parte del formulario los sigue necesitando? No cambia el comportamiento observable ni
  los criterios de aceptación — se resuelve al implementar, revisando `dependencias.json` y el resto
  del formulario.
