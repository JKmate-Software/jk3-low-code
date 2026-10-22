## Context

Ver `proposal.md` (Why) para la motivación. Este documento asume ese contexto y se apoya en lo ya
validado por `flc-estados-accionables-tickets` (todavía sin archivar):

- `DET_RECLAMOS_CLIENTES` es historial append-only (par `COD_RECLAMO`+`COD_MENSAJE_CLIENTE`, el
  "estado actual" es el último hito por `FECHA_ORDEN`). Ya se probó y descartó insertar un hito
  nuevo para una migración masiva (pisa `FECHA_ORDEN`, rompe métricas de antigüedad, genera
  mensajes fantasma) — el patrón correcto es `UPDATE` directo de `COD_RESULTADO_RECLAMO` sobre la
  fila del último hito, con rollback de los valores originales.
- El ticket **no** guarda `COD_ESTADO_RECLAMO` por separado: ni `RECLAMOS` ni
  `DET_RECLAMOS_CLIENTES` tienen esa columna (confirmado con `extract_ddl` de ambas tablas en esta
  exploración). El estado siempre se deriva vía `DET_RECLAMOS_CLIENTES.COD_RESULTADO_RECLAMO →
  RESULTADOS_RECLAMOS.COD_ESTADO_RECLAMO → ESTADOS_RECLAMOS`. Esto simplifica la migración: solo
  hay que tocar una columna, nunca dos en sincronía.
- `ESTADOS_RECLAMOS.VISIBLE_FILTRO`/`ORDEN_FILTRO` y `PROC_GET_ESTADOS_FILTRO` ya existen (altas del
  change anterior) — ocultar un estado es un `UPDATE` de catálogo, no requiere DDL nuevo.
- `RESULTADOS_RECLAMOS` no tiene ningún flag reusable: `CERRADO`, `ARCHIVADO`, `LEGMIG`,
  `CONTACTADO`, `GENERA_NOTIFICACION_COB` están en `0`/`NULL` en las 19 filas actuales (confirmado
  por consulta directa) — de ahí la columna nueva `ACTIVO`.

## Goals / Non-Goals

**Goals:**
- Aplicar la tabla de equivalencias de estados/resultados sin crear ningún `COD_ESTADO_RECLAMO`
  nuevo — reutilizar filas existentes, renombrando y ocultando.
- Dejar el catálogo de resultados con una distinción activo/inactivo reusable por cualquier
  selector futuro, sin una columna de equivalencia hardcodeada (el mapeo vive solo en el script de
  migración, de una vez).
- No dejar ningún flujo automático (cierre, agenda, semáforo del portal) alimentando en silencio un
  resultado que pasó a inactivo.

**Non-Goals:**
- No se toca ninguna UI más allá de fixes puntuales encontrados en el camino (dos procedures del
  semáforo del portal, y un fix de JS en `emisionreclamo` encontrado por verificación manual — ver
  Decisión 6). `dashboardTicketsInterno`/`misTicketsInterno` (más allá del filtro `ACTIVO=1` ya
  backend) quedan fuera (ver proposal.md "Fuera de alcance").
- No se reclasifica el "catch-all" `EN GESTIÓN` en colas más finas — eso ya quedó resuelto por
  `flc-estados-accionables-tickets`, no es objeto de este change.
- No se agrega ninguna columna de equivalencia en `RESULTADOS_RECLAMOS` (ej. "equivalente a") — la
  migración es una ejecución única, no un mapeo que deba persistir.

## Decisions

### 1. `ACTIVO` como columna nueva, no reutilizar `CERRADO`/`ARCHIVADO`

Las columnas existentes están sin usar en todas las filas actuales — reutilizar cualquiera
mezclaría una semántica no probada con la semántica nueva de "seleccionable por el operador".
`ACTIVO SMALLINT DEFAULT 1` es explícito y no colisiona con lo que esas columnas pudieran significar
en el futuro.

### 2. Resultados activos: reutilizar 12 filas + 1 alta, nunca `COD_RESULTADO_RECLAMO` nuevo para uno
   ya existente

De los 19 `RESULTADOS_RECLAMOS` actuales, 12 pasan a formar parte del set de 13 activos (mismo
código, a veces renombrados o con el FK `COD_ESTADO_RECLAMO` movido); 7 pasan a `ACTIVO=0` sin
tocarse más (conservan su FK actual, aunque apunte a un estado oculto — son históricos, invisibles
vía `ACTIVO=0`, no hace falta migrarles el estado). La única fila nueva es
`ESPERANDO INFORMACIÓN DEL CLIENTE` bajo `ESPERANDO SU RESPUESTA` (`101`).

| Resultado (cod) | Antes | Después |
|---|---|---|
| PARA REVISAR (11) | DESCRIPCION igual, estado 2 | estado 4 (mover FK) |
| A PRESUPUESTAR (18) | ACTIVO implícito 0 (en desuso), estado 2 | renombrar a PARA PRESUPUESTAR, ACTIVO=1 |
| PARA ENVIAR PRESUPUESTO (13) | estado 2 | sin cambios |
| PARA AGENDAR (12) | estado 2 | sin cambios |
| EN GESTIÓN (14) | estado 2 | sin cambios |
| PRESUPUESTO PENDIENTE APROBACIÓN (8) | estado 101 | sin cambios |
| — | — | ALTA: ESPERANDO INFORMACIÓN DEL CLIENTE, estado 101, ACTIVO=1 |
| PENDIENTE DE CONFIRMACIÓN DEL CLIENTE (17) | estado 8 | renombrar a ESPERANDO CONFIRMACIÓN DE CIERRE |
| A FACTURAR (15) | estado 3 | estado 8 (mover FK) |
| FINALIZADO OK (5) | estado 3 | sin cambios |
| FACTURADO (16) | estado 3 | sin cambios |
| CANCELADO (100) | estado 100 | sin cambios |
| PRESUPUESTO RECHAZADO (7) | estado 100 | sin cambios |
| INICIADO (3), PENDIENTE DE ANALISIS (10), EN TRÁMITE genérico (2), INICIADO Y EN TRÁMITE (4), AGENDADO (9), PRESUPUESTO APROBADO (6), CERRADO (102) | — | ACTIVO=0, FK sin tocar |

### 3. Migración: `UPDATE` set-based sobre el último hito, mismo patrón que la pasada anterior

Un solo `UPDATE` sobre `DET_RECLAMOS_CLIENTES` filtrando, por `COD_RECLAMO`, la fila cuyo
`FECHA_ORDEN` es el máximo para ese reclamo (equivalente al `ROW_NUMBER() OVER (PARTITION BY
COD_RECLAMO ORDER BY FECHA_ORDEN DESC)` ya usado en otros procedures de este dominio) y cuyo
`COD_RESULTADO_RECLAMO` actual está en el set de 7 legacy, excluyendo tickets ya `FINALIZADO`. El
nuevo valor sale de un `CASE` literal con las 7 equivalencias (no un JOIN contra una tabla de
mapeo — evita crear y después tener que limpiar una columna de equivalencia). Rollback: tabla
`db-scripts/.../rollback/` con `COD_RECLAMO`, `COD_MENSAJE_CLIENTE`, `COD_RESULTADO_RECLAMO`
original de cada fila tocada.

### 4. Repunte de macros `TICKCIERRE`/`TICKAGEND` en este mismo change, no en la próxima pasada

Ambas alimentan automáticamente resultados que pasan a `ACTIVO=0` (`CERRADO` y `AGENDADO`
respectivamente). No repuntarlas ahora dejaría *todo cierre y toda agenda posteriores a este
change* generando hitos con un resultado inactivo — un problema activo, no solo histórico. El
repunte es un `UPDATE` de una fila por macro, sin tocar ningún procedure.

### 5. Fix de `PROC_GET_MENS_PEND_X_CLI`/`PROC_GET_MENSAJES_PEND_X_USU2`: comparación por código, no
   por texto

Relevamiento completo (tarea 1 del pedido original) sobre ~97 procedures que referencian
`ESTADOS_RECLAMOS`/`RESULTADOS_RECLAMOS`, triggers (`RDB$TRIGGERS`) y vistas (`RDB$VIEW_SOURCE`,
ninguna coincidencia): el resto solo hace `JOIN`/`SELECT` por código y expone el texto como salida,
nunca compara contra él. Los dos procedures de arriba sí comparan `RESULTADO_TRAMITE = 'INICIADO'`
para decidir el color de un semáforo (`SEMAFORO`) consumido por el portal cliente
(webservices `Get_Mens_Pend_Cli`/`Get_Mens_Pend_Cli_Band`, categoría `JKMTWEB3`). Como `INICIADO`
(cod 3) pasa a `ACTIVO=0`, esa rama quedaría muerta en silencio tras la migración (ningún ticket
abierto vuelve a tener ese resultado). Se reemplaza la condición por `COD_ESTADO_RECLAMO = 4`
(`NUEVO`) — mismo comportamiento observable ("ticket recién creado, sin revisar"), sin tocar ninguna
UI. La rama `RESULTADO_TRAMITE = 'FINALIZADO'` en los mismos procedures ya es código muerto hoy
(ningún resultado se llama literalmente así) y es anterior a este change — no se toca.

### 6. Hallazgo de verificación manual: macros adicionales que alimentan resultados inactivados

El relevamiento de la tarea 1 (Decisión 5) cubrió comparaciones de TEXTO contra `ESTADO`/`DESCRIPCION`,
pero no un segundo mecanismo: macros de `CONFIGURACION_GENERAL` cuyo `VALOR_ENTERO` es directamente
un `COD_RESULTADO_RECLAMO` que este change inactiva. La verificación manual (tasks.md 6.2) encontró
uno al crear un ticket nuevo (74820): quedó con acción `INICIADO` en vez de `PARA REVISAR`. Una
consulta sistemática (`SELECT ... WHERE VALOR_ENTERO IN (3,10,2,4,9,6,102)`, el set completo de
códigos legacy) encontró 2 macros reales además de `TICKCIERRE`/`TICKAGEND` (ya cubiertas en
Decisión 4):

- **`ESTRCLAUTG`** ("Reclamo Activo") = `3` (`INICIADO`) — leída por `abm/emisionreclamo`
  (`eventos/170421171-FORM_SCRIPTS.js`, `obtenerCodResultadoReclamoObligatorio`) para el alta de
  ticket nuevo. `TICKINICI` (creada por `flc-estados-accionables-tickets` específicamente para esto,
  ya con el valor correcto `11`) no la lee ningún código — era una macro "fantasma", nunca cableada.
  **Decisión del desarrollador**: no repuntar `ESTRCLAUTG` (sería parchear el síntoma); consolidar
  editando el JS para que lea `TICKINICI`, la macro realmente correcta. `ESTRCLAUTG` queda sin uso
  (confirmado por grep: ningún otro formulario tomado la referencia).
- **`PRESAPROTI`** ("Presupuesto Aprobado") = `6` (`PRESUPUESTO APROBADO`) — leída por
  `PROC_APR_PRES_TICKET_PORTAL` al aprobar un presupuesto. Sin macro moderna equivalente para
  consolidar (no es un caso de duplicación como `ESTRCLAUTG`/`TICKINICI`) — se repunta su valor a
  `12` (`PARA AGENDAR`), mismo patrón que `TICKCIERRE`/`TICKAGEND`.

`CANTTARACT` ("Cantidad de tareas en curso permitidas") también matcheó la consulta (`VALOR_ENTERO=4`)
pero es un límite numérico sin relación con resultados de reclamo — descartado como falso positivo.

Alcance explícitamente descartado para esta pasada (decisión del desarrollador, ver proposal.md):
el array hardcodeado de `dashboardTicketsInterno/eventos/170421174-FORM_SCRIPTS.js` y el texto
`'PRESUPUESTO APROBADO'` en `misTicketsInterno/eventos/170421179-FORM_SCRIPTS.js` — ambos quedan
documentados como deuda conocida, se resuelven junto con el resto de esos formularios en la próxima
pasada.

## Risks / Trade-offs

- **[Riesgo] Mover el FK `COD_ESTADO_RECLAMO` de `PARA REVISAR` y `A FACTURAR` afecta cualquier
  consulta que ya los junte con su estado viejo** → Mitigación: el relevamiento de dependencias no
  encontró ninguna comparación de texto contra esos dos resultados específicos (solo contra
  `INICIADO`); los ~97 procedures que los referencian lo hacen por `COD_RESULTADO_RECLAMO` (código
  fijo, no cambia) o muestran `RR.COD_ESTADO_RECLAMO`/`ESTADO` como columna de salida, que
  simplemente va a reflejar el nuevo estado — comportamiento deseado, no una regresión.
- **[Riesgo] La migración toca potencialmente cientos de tickets activos en un solo `UPDATE`** →
  Mitigación: es set-based (no cursor), se ejecuta como script en `db-scripts/` con confirmación
  explícita del desarrollador antes de correr, y debía llevar rollback de los valores originales por
  fila (mismo protocolo que la migración de la pasada anterior, que movió ~1259 filas sin
  incidentes).
- **[Materializado en DESARROLLO, 2026-10-21] El respaldo fila por fila de la migración de tickets
  (tasks.md 4.2) se dejó como instrucción para generar "inmediatamente antes" de ejecutar el script,
  en vez de generarlo el propio agente y mostrarlo junto con el script al pedir confirmación. El
  desarrollador ejecutó el `UPDATE` (6 tickets) antes de que ese respaldo existiera; el valor
  original de `COD_RESULTADO_RECLAMO` quedó irrecuperable (`DET_RECLAMOS_CLIENTES` se pisa in place,
  sin versionado histórico confiable en Firebird tras commit/sweep)** → Aceptado sin rollback en
  DESARROLLO (6 tickets, riesgo bajo, confirmado por el desarrollador). Corregido para cualquier
  entorno futuro: todo script de migración/`UPDATE` destructivo sobre datos existentes que necesite
  un respaldo fila por fila debe traer ese respaldo ya generado (consulta de solo lectura corrida por
  el agente) en el momento de mostrarse para confirmación — nunca como paso manual delegado a que
  alguien lo corra por su cuenta en el momento justo. Ver encabezado de
  `db-scripts/misTicketsInterno/aplicados/20261021-migrar-tickets-abiertos-a-equivalente-activo.sql`.
- **[Materializado en DESARROLLO, 2026-10-21] El relevamiento de dependencias (Decisión 5) solo buscó
  comparaciones de TEXTO, no macros cuyo `VALOR_ENTERO` apunta directamente a un `COD_RESULTADO_RECLAMO`
  inactivado** → se manifestó como ticket nuevo (74820) cayendo en `INICIADO` en vez de `PARA REVISAR`.
  Corregido (ver Decisión 6) y verificado con una consulta sistemática sobre los 7 códigos legacy.
  Para la próxima vez que se inactiven/renombren resultados: sumar esa consulta
  (`CONFIGURACION_GENERAL` por `VALOR_ENTERO`) al relevamiento de dependencias desde el inicio, no
  solo tras un fallo en verificación manual.
- **[Trade-off] `detalleTicketInterno`, `detalleTicket`, `misTickets`, `dashboardTicketsCliente` no
  están tomados en este checkout** → no se pudo grepear su JS en busca de comparaciones de texto
  adicionales. No bloquea este change (son pantallas, no el modelo de datos), pero queda como
  verificación pendiente la próxima vez que se tome cualquiera de esos formularios.
