## Why

El change `flc-estados-accionables-tickets` ya separó el modelo en dos tablas (`ESTADOS_RECLAMOS.ESTADO`
lo que ve el cliente, `RESULTADOS_RECLAMOS.DESCRIPCION` la acción interna que cuelga de un estado) y
dejó un relevamiento del catálogo real (`docs/estados-y-acciones-tickets-interno.md`) con un gap
documentado: ningún estado distingue "recién creado" de "en trámite hace semanas", `AGENDADO` y
`PRESUPUESTO APROBADO` siguen siendo estados completos en vez de resultados bajo `EN TRÁMITE`, y el
catálogo legacy (`INICIADO`, `INICIADO Y EN TRÁMITE`, `A PRESUPUESTAR`, `PENDIENTE DE ANÁLISIS`,
`CERRADO`) sigue sin una tabla de equivalencias formal. El equipo ya resolvió esas decisiones
abiertas — este change las aplica: solo el modelo de datos y su migración, sin tocar todavía
`misTicketsInterno` ni el dashboard (salvo los fixes puntuales de Impact, incluido uno de JS en
`emisionreclamo` encontrado durante la verificación manual).

## What Changes

- Se consolida `ESTADOS_RECLAMOS` en 6 estados visibles (`VISIBLE_FILTRO=1`): `NUEVO` (renombrado
  desde `INICIADO`), `EN TRÁMITE` (sin cambios), `ESPERANDO SU RESPUESTA` (renombrado desde
  `PENDIENTE`), `RESUELTO` (renombrado desde `PENDIENTE DE CONFIRMACIÓN DEL CLIENTE`), `FINALIZADO`
  y `CANCELADO` (sin cambios). Se ocultan (`VISIBLE_FILTRO=0`, no se borran) `PRESUPUESTO APROBADO`,
  `AGENDADO` e `INICIADO Y EN TRÁMITE` — dejan de usarse para altas nuevas.
- Se agrega la columna `RESULTADOS_RECLAMOS.ACTIVO` (`SMALLINT DEFAULT 1`) — no existe hoy ningún
  flag reusable en la tabla. 13 resultados quedan activos (reutilizando 12 filas existentes +
  1 fila nueva, `ESPERANDO INFORMACIÓN DEL CLIENTE`); 7 resultados legacy pasan a `ACTIVO=0` sin
  borrarse (el historial de `DET_RECLAMOS_CLIENTES` los referencia).
- Dos resultados activos cambian de estado padre (mismo `COD_RESULTADO_RECLAMO`, solo se mueve el FK
  `COD_ESTADO_RECLAMO`): `PARA REVISAR` pasa de `EN TRÁMITE` a `NUEVO`; `A FACTURAR` pasa de
  `FINALIZADO` a `RESUELTO`.
- Se renombran 2 resultados existentes: `A PRESUPUESTAR` → `PARA PRESUPUESTAR` (y se reactiva,
  estaba en desuso) y `PENDIENTE DE CONFIRMACIÓN DEL CLIENTE` → `ESPERANDO CONFIRMACIÓN DE CIERRE`.
- Se repuntan 3 macros de `CONFIGURACION_GENERAL` que hoy alimentan resultados que pasan a
  `ACTIVO=0`: `TICKCIERRE` (cierre de ticket) de `CERRADO` a `FINALIZADO OK`; `TICKAGEND` (agendar
  evento) de `AGENDADO` a `EN GESTIÓN`; `PRESAPROTI` (aprobar presupuesto) de `PRESUPUESTO APROBADO`
  a `PARA AGENDAR`. Sin este repunte, cerrar, agendar o aprobar un presupuesto seguiría alimentando
  un resultado inactivo indefinidamente.
- **Hallazgo de la verificación manual post-aplicación**: el alta de ticket nuevo (`abm/emisionreclamo`)
  no usaba la macro `TICKINICI` (creada por el change anterior, ya con el valor correcto) sino una
  macro distinta y más vieja, `ESTRCLAUTG`, que seguía apuntando al resultado inactivado `INICIADO`
  — un ticket recién creado quedaba con acción `INICIADO` en vez de `PARA REVISAR`. Se corrige
  editando `eventos/170421171-FORM_SCRIPTS.js` para que lea `TICKINICI` (consolidación, no solo
  corregir el valor de `ESTRCLAUTG`, que queda sin uso).
- Se migran los tickets abiertos (no finalizados) cuyo último resultado es uno de los 6 resultados
  legacy "abiertos" que pasan a `ACTIVO=0` (el séptimo, `CERRADO`, cuelga de `FINALIZADO` y por
  construcción nunca es un ticket abierto — queda `ACTIVO=0` sin reclasificar tickets ya cerrados),
  a su equivalente activo (`UPDATE` directo de `COD_RESULTADO_RECLAMO` sobre la fila del
  último hito, sin tocar `FECHA_ORDEN` ni insertar un hito nuevo — mismo patrón ya validado en
  `flc-estados-accionables-tickets`, ver design.md de ese change).
- **BREAKING** (solo a nivel de datos/catálogo): los literales de texto `INICIADO`, `PENDIENTE` y
  `PENDIENTE DE CONFIRMACIÓN DEL CLIENTE` dejan de existir como `ESTADOS_RECLAMOS.ESTADO` — cualquier
  consumidor que compare por texto en vez de por código debe revisarse (ver Impact, ya relevado).

### Fuera de alcance de esta pasada

Explícitamente acordado con el desarrollador — no hacer en este change:
- Tocar `dashboardTicketsInterno` o `misTicketsInterno` (UI, filtros, badges). El dashboard tiene
  arrays JS hardcodeados con `'INICIADO'`/`'PENDIENTE'` (`FORM_SCRIPTS.js` del formulario, líneas
  18-29) que van a dejar de contar esos tickets apenas se aplique el rename — deuda conocida,
  aceptada, se corrige cuando se cierre ese formulario a fondo en la próxima pasada.
- El texto `'PRESUPUESTO APROBADO'` en `misTicketsInterno/eventos/...FORM_SCRIPTS.js` (líneas 1058,
  1072, 1077) — ya tiene un fallback numérico seguro (`TIENE_PRESUPUESTO_APROBADO === 1`), no se
  rompe, solo queda código muerto. Se limpia en la próxima pasada.
- Triage de tickets en `EN GESTIÓN`, cálculo de "sin movimiento", cierre automático, botones de
  confirmación en el portal, rediseño de `misTicketsInterno`.

## Capabilities

### New Capabilities
- `mis_tickets_interno/consolidacion-estados-acciones`: catálogo final de 6 estados visibles y
  13 resultados activos (con sus 7 equivalentes legacy marcados `ACTIVO=0`), reglas para selectores
  de acción (solo `ACTIVO=1`) y comportamiento esperado de la migración de tickets abiertos.

### Modified Capabilities
(ninguna — `flc-estados-accionables-tickets` todavía no está archivado, no hay spec sincronizada en
`openspec/specs/` sobre la que declarar una modificación)

## Impact

**Código/formulario afectado**:
- `abm/emisionreclamo` (**MODIFICADO**, riesgo BAJO, hallazgo de verificación manual post-aplicación
  — no estaba en el alcance original): su alta de ticket nuevo usaba la macro `ESTRCLAUTG`
  ("Reclamo Activo", apuntaba a `3`/`INICIADO`, inactivado por este change), no `TICKINICI` como
  asumía el change anterior. `eventos/170421171-FORM_SCRIPTS.js` (`obtenerCodResultadoReclamoObligatorio`)
  se corrige para leer `TICKINICI` — consolidación pedida por el desarrollador en vez de solo
  repuntar el valor de `ESTRCLAUTG`, que queda sin uso (confirmado, ningún otro formulario tomado la
  referencia).
- `PROC_APR_PRES_TICKET_PORTAL` (**MODIFICADO vía dato, no DDL**, mismo hallazgo): usa la macro
  `PRESAPROTI` ("Presupuesto Aprobado") para el hito al aprobar un presupuesto — apuntaba a `6`
  (`PRESUPUESTO APROBADO`, inactivado). Repuntada a `12` (`PARA AGENDAR`); sin macro moderna
  equivalente para consolidar.
- `PROC_GET_MENS_PEND_X_CLI` y `PROC_GET_MENSAJES_PEND_X_USU2` (**MODIFICADO**, riesgo BAJO): ambos
  alimentan el semáforo de mensajes pendientes del portal cliente (webservices `Get_Mens_Pend_Cli` /
  `Get_Mens_Pend_Cli_Band`, categoría `JKMTWEB3`) y comparan `RESULTADO_TRAMITE = 'INICIADO'` por
  texto para decidir el color. Ese resultado pasa a `ACTIVO=0` en este change, dejando la rama muerta
  en silencio (el semáforo degradaría siempre a `'Celeste'`). Se corrige la comparación a
  `COD_ESTADO_RECLAMO = 4` (mismo comportamiento observable, sin tocar ninguna UI). La rama
  preexistente `RESULTADO_TRAMITE = 'FINALIZADO'` (ya muerta hoy, ningún resultado se llama así
  literalmente) no se toca — no está relacionada con este change.

**Tools MCP**: ninguna (este change no crea/modifica controles, eventos ni columnas de grilla).

**Cambios de BD** (scripts en `db-scripts/misTicketsInterno/pendientes/` — este change no toca un
único formulario, pero el resultado principal que ve el operador es la columna ACCION/los badges de
`misTicketsInterno`, así que se ubica ahí, siguiendo el mismo criterio que `dashboardTicketsInterno`
en el change anterior):
- DDL: `ALTER TABLE RESULTADOS_RECLAMOS ADD ACTIVO SMALLINT DEFAULT 1`.
- UPDATE de catálogo: renombres y `VISIBLE_FILTRO` en `ESTADOS_RECLAMOS` (3 filas); renombres,
  movimiento de FK y `ACTIVO` en `RESULTADOS_RECLAMOS` (9 filas existentes) + 1 `INSERT` (resultado
  nuevo `ESPERANDO INFORMACIÓN DEL CLIENTE`).
- UPDATE de `CONFIGURACION_GENERAL`: `TICKCIERRE` y `TICKAGEND` (2 filas).
- UPDATE de migración: tickets abiertos con resultado legacy → equivalente activo (set-based, con
  rollback de los valores originales por fila afectada).
- **MODIFICADO** `PROC_GET_MENS_PEND_X_CLI`, `PROC_GET_MENSAJES_PEND_X_USU2` (ver arriba).

**Relevamiento de dependencias por texto** (tarea 1 del pedido original, completo — ver design.md):
barrido sobre ~97 procedures que referencian `ESTADOS_RECLAMOS`/`RESULTADOS_RECLAMOS`, triggers y
vistas (ninguna vista las referencia). Limpio salvo los 2 procedures de arriba — el resto solo
muestra el texto como salida, nunca compara contra él.

**Dependencias nuevas a declarar en `dependencias/dependencias.json`**: ninguna (no se crean
webservices ni se linkean a ningún formulario en esta pasada).

**Trazabilidad**: sin ticket ni tarea JKmate de origen — decisión interna del equipo, documentada en
`docs/estados-y-acciones-tickets-interno.md` §4-6 (gap y "próximo paso sugerido").
