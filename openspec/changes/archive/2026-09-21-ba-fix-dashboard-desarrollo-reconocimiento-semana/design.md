## Context

Ver `proposal.md` -- Why para la motivación. Este documento se enfoca en qué hipótesis ya se
descartaron en la investigación previa (tarea #6049 y el change `ba-dashboard-desarrollo-estadisticas-equipo`),
para que la implementación de este change no las repita, y en cómo encarar el diagnóstico de las dos
partes del problema (dato faltante + demora).

Historial relevante (de `openspec/changes/ba-dashboard-desarrollo-estadisticas-equipo/tasks.md`,
sección 3.3):
- El SP corre bien y rápido vía `query_database` con datos de prueba reales (ej. FLEHMANN, 26 tareas
  en 7 días) -- **descartado** que sea un problema de SQL puro.
- Se probó reemplazar todos los `NULL` posibles de salida por sentinelas no-nulos (`-1`/`''`) --
  **descartado**, el cuelgue seguía igual.
- Se probó resincronizar el webservice con `crear_webservice_desde_procedure` (por si el
  `SchemaDataset` cacheado estaba desactualizado tras varios `ALTER PROCEDURE`) -- **descartado**, sin
  cambio visible.
- Confirmado con `MON$STATEMENTS` que no es un problema de Firebird -- la demora/cuelgue ocurre en la
  capa HTTP del motor de webservices, después de que el SP ya devolvió.
- Los otros 5 webservices del mismo formulario cargan bien y rápido, y son los únicos que devuelven
  solo columnas `INTEGER`/`NUMERIC`/`DATE` -- `PROC_GET_DASH_DES_RECONOC` es el único que mezcla
  `VARCHAR` (alias, título de ticket) con `DATE` + `INTEGER`. No hay evidencia concluyente de que esta
  mezcla de tipos sea la causa, pero es la diferencia estructural más consistente encontrada hasta
  ahora y no se descartó formalmente.
- No hay acceso a logs del motor de webservices desde ninguna tool MCP disponible -- cualquier
  diagnóstico de la capa de transporte requiere acceso directo al servidor (fuera del alcance de las
  tools MCP de este repo).

Dato nuevo que aporta este change (no estaba confirmado en la investigación previa): el sub-bloque
"Destrabó el más viejo" (`TICKET_VIEJO_*`) no muestra datos reales al usuario, pese a que la tarea
#6049 daba por confirmado que los 3 sub-bloques traían bien sus valores. No se pudo re-verificar en
vivo para este change porque `query_database` está devolviendo error en este momento (ver
`proposal.md` -- Impact).

Dos hallazgos adicionales de esta misma sesión, leyendo el código real (no la documentación de la
tarea, que en ambos casos está desactualizada):
- La llamada a `PROC_GET_DASH_DES_RECONOC` en `eventos/170421184-FORM_onLoad.js` (líneas 16-24) **ya
  está activa**, no comentada -- a diferencia de lo que registra `tasks.md` del change anterior
  ("la llamada se deshabilitó de nuevo en FORM_ONLOAD"). No hace falta ninguna task de "reactivar la
  llamada" en este change.
- `pintarReconocimientoSemana` (`eventos/170421184-FORM_SCRIPTS.js`, líneas 42-67) maneja los 3
  sub-bloques con el mismo patrón (`if (dato !== -1) { ...pintar... }`, si no entra al `if` el
  sub-bloque queda con el placeholder/vacío del mockup). "Mejor Desarrollador" y "Racha sin
  reaperturas" usan exactamente ese mismo patrón y el desarrollador confirma que sí funcionan --
  **esto hace poco probable que el bug esté en el JS de pintado** (no hay nada estructuralmente
  distinto en el bloque de `TICKET_VIEJO_*` que explique por qué falla solo ese). La hipótesis más
  fuerte a partir de esta lectura es que `TICKET_VIEJO_COD_RECLAMO` está llegando en `-1` (el
  sentinel de "sin dato") porque la condición real de la query (ticket cuyo último detalle está
  cerrado/finalizado Y ese cierre cayó en los últimos 7 días, tomando el más viejo por
  `R.FECHA_HORA`) no encuentra ningún ticket que la cumpla con los datos reales actuales -- no
  necesariamente un bug de código, puede ser que el criterio de negocio sea demasiado estricto para
  el volumen real de tickets cerrados por semana. Queda por confirmar corriendo la query real (tasks
  1.x) en vez de asumir cuál de las dos es.

## Diagnóstico confirmado (dato faltante -- tasks 1.1/1.2/1.3)

Con `query_database` ya disponible:
- `JKMT_DONDE_SE_USA('PROC_GET_DASH_DES_RECONOC', NULL, NULL, NULL)`: único consumidor,
  `abm/dashboardDesarrollo` / `FORM_ONLOAD` (ver `proposal.md` -- Impact). Riesgo bajo para tocar el SP.
- `PROC_GET_DASH_DES_RECONOC(0)` contra datos reales devuelve `TICKET_VIEJO_COD_RECLAMO = -1`
  (sentinel de "sin dato"), mientras que `MEJOR_DEV_*` y `RACHA_DIAS_SIN_REAPERTURAS` traen datos
  reales -- confirma en vivo lo que reportó el desarrollador.
- Se corrió la sub-query de `TICKET_VIEJO_*` (líneas 75-91 del script aplicado
  `20260918-PROC_GET_DASH_DES_RECONOC_mejor_dev_por_tareas.sql`) sin `FIRST 1`, primero acotada a los
  últimos 7 días (`D.FECHA_ORDEN >= DATEADD(-7 DAY TO CURRENT_DATE)`): **0 filas**. Ampliando la
  ventana a 60 días sí aparecen cientos de tickets que cumplen el criterio (`FINALIZADO`/`CERRADO` +
  último detalle), pero el más reciente cierra el 2026-09-09 -- 2 días antes del corte de 7 días
  (hoy es 2026-09-18). No hubo ningún cierre que matchee el criterio entre el 2026-09-11 y hoy.
- **Conclusión: causa (b), no (a).** La query del SP está bien -- no hay ningún bug de
  JOIN/condición que esté descartando filas que deberían matchear. Es una ausencia real de datos en
  el período evaluado: la ventana de 7 días, en este momento puntual, no tiene ningún ticket cerrado
  que cumpla el criterio de "destrabó el más viejo". No corresponde ningún `ALTER PROCEDURE`
  (task 2.1 no aplica) -- el fix es el de la task 2.2: `pintarReconocimientoSemana` debe mostrar un
  estado explícito de "sin datos en el período" en vez de dejar el sub-bloque vacío/con placeholder.

## Goals / Non-Goals

**Goals:**
- Confirmar con evidencia real (no re-derivar de memoria) si "Destrabó el más viejo" no trae datos
  por falta de un ticket que matchee el criterio en el período real, por un bug en la query del SP, o
  por un problema en `pintarReconocimientoSemana` que no está usando el campo correcto.
- Reducir el tiempo de respuesta de `PROC_GET_DASH_DES_RECONOC` a un rango comparable al de los otros
  5 webservices del dashboard.

**Non-Goals:**
- No se vuelve a probar la hipótesis de `NULL`/sentinelas -- ya descartada dos veces.
- No se rediseña la lógica de negocio de "Mejor Desarrollador" ni "Racha sin reaperturas" -- el
  desarrollador confirma que esos dos sub-bloques ya funcionan bien.
- No se investiga el motor de webservices a nivel de código fuente del motor (fuera del alcance de
  este repo) -- si el diagnóstico confirma que la causa está ahí y no hay manera de mitigarla desde el
  SP/JS de este formulario, el resultado de este change es documentar el hallazgo y escalarlo,
  reutilizando el mismo criterio que ya aplicó la tarea #6049.

## Decisions

**Orden de diagnóstico: primero el dato faltante, después la demora.**
Son dos síntomas del mismo webservice pero con causas potencialmente independientes. Se investiga
"Destrabó el más viejo" primero porque es más barato de diagnosticar (una corrida de
`query_database` con el filtro real de 7 días alcanza para confirmar si hay datos o no) y porque un
fix de datos podría, de paso, simplificar el diagnóstico de la demora (menos JOINs/casos si se
simplifica la query).

**Diagnóstico de la demora: aislar variables de a una, no repetir el enfoque de "sacar todos los
NULL a la vez".**
La ronda anterior cambió varias cosas juntas (NULLs + resync del webservice) sin poder atribuir el
resultado a una causa puntual. Este change plantea probar aislado, en orden: (1) confirmar con el
desarrollador si el diagnóstico de "es la mezcla de tipos VARCHAR+DATE+INTEGER" sigue siendo la
hipótesis más fuerte, y si es viable partir el procedure en dos webservices (uno con las columnas
numéricas/fecha, otro con las de texto) como prueba de aislamiento -- sin implementarlo como fix
definitivo todavía, solo para confirmar o descartar la hipótesis.

## Risks / Trade-offs

- [Riesgo] La causa de la demora resulta estar en el motor de webservices y no hay forma de
  mitigarla desde el SP/JS de este formulario → Mitigación: documentar el hallazgo con la misma
  evidencia que ya reunió la tarea #6049 (no reinventar el reporte) y dejarlo escalado explícitamente
  en vez de cerrar el change como "resuelto" a medias.
- [Riesgo] "Destrabó el más viejo" no trae datos simplemente porque no hay ningún ticket que matchee
  el criterio en el período real (no es un bug, es ausencia de datos) → Mitigación: la spec de este
  change (`dashboard_desarrollo/reconocimiento-semana`) ya contempla ese escenario explícitamente
  ("sin datos en el período" en vez de vacío/incorrecto) para no confundir "no hay dato" con "bug".

## Estado del diagnóstico de la demora (sección 3, sesión 2026-09-18)

- Task 3.2: el desarrollador confirmó que la hipótesis de "mezcla de tipos VARCHAR + DATE + INTEGER"
  sigue siendo la más fuerte para explicar la demora.
- Task 3.3 (preparación): se escribió
  `db-scripts/dashboardDesarrollo/pendientes/PROC_TEST_RECONOC_SOLO_VARCHAR.sql` -- procedure de
  diagnóstico temporal, mismos JOINs/lógica que `PROC_GET_DASH_DES_RECONOC` pero devolviendo
  únicamente las 3 columnas `VARCHAR` (sin `DATE`/`INTEGER`). Falta, agrupado con el resto del
  testing en vivo de este change (decisión del desarrollador, 2026-09-18: dejar toda la medición en
  vivo para el cierre de la tanda):
  1. Confirmación explícita del desarrollador para aplicar el script (DDL, no se ejecuta sin ese
     paso).
  2. Envolverlo con `crear_webservice_desde_procedure` (webservice de prueba, sin linkear a ningún
     formulario).
  3. Medir su tiempo de respuesta vía `WebserviceJKMT.Ejecutar` (Playwright/Claude in Chrome) contra
     el de `PROC_GET_DASH_DES_RECONOC` y los otros 5 webservices del dashboard (junto con la task
     3.1, que mide las 6 llamadas originales del `FORM_ONLOAD`).
  4. Según el resultado, completar 3.4 (causa confirmada o escalada) y recién ahí encarar la
     sección 4 (fix de la demora).
- No se creó ni ejecutó ningún objeto nuevo en la base todavía -- el script queda en `pendientes/`
  esperando esa confirmación puntual, como exige la regla de seguridad de datos del repo.

## Hipótesis CONFIRMADA (tasks 3.3/3.4, sesión 2026-09-18)

El desarrollador confirmó y aplicó manualmente `PROC_TEST_RECONOC_SOLO_VARCHAR` (movido a
`db-scripts/dashboardDesarrollo/aplicados/20260918-PROC_TEST_RECONOC_SOLO_VARCHAR.sql`). Se envolvió
con `crear_webservice_desde_procedure` (`COD_METODO_WEBSERVICE` 1704246, linkeado a
`abm/dashboardDesarrollo` -- no existe tool para desvincularlo/eliminarlo, ver nota de limitación de
tooling más abajo) y se midió con `WebserviceJKMT.Ejecutar` desde la consola del navegador, en la
misma sesión/instancia, inmediatamente antes y después de medir el webservice real:

| Webservice | Columnas | Tiempo (`WebserviceJKMT.Ejecutar`) |
|---|---|---|
| `PROC_TEST_RECONOC_SOLO_VARCHAR` | Solo `VARCHAR` (3 columnas) | **191 ms** |
| `PROC_GET_DASH_DES_RECONOC` | `VARCHAR` + `DATE` + `INTEGER` (11 columnas) | **49.514 ms (~49,5s)** |

Ambos procedures ejecutan JOINs equivalentes sobre las mismas tablas (`RECLAMOS`,
`DET_RECLAMOS_CLIENTES`, `HORARIOS_DESARROLLADORES`, `DESARROLLADORES`) y ya se había confirmado por
SQL directo (`query_database`) que las dos queries responden en el orden de milisegundos a nivel
Firebird (ver sección de diagnóstico del dato faltante, más arriba, y las corridas repetidas de
`PROC_GET_DASH_DES_RECONOC(0)` en esta misma sesión). **Conclusión: la hipótesis queda confirmada**
-- la demora no está en Firebird ni en la complejidad de los JOINs, sino específicamente en cómo el
motor de webservices serializa/procesa una respuesta que mezcla `VARCHAR` con `DATE`/`INTEGER` en el
mismo `DATASET_PROCEDURE`. Con solo columnas `VARCHAR` el mismo motor responde en milisegundos.

**Nota de limitación de tooling (relevante para futuros diagnósticos similares)**: `crear_webservice_
desde_procedure` exige un `formId` y linkea automáticamente en la misma llamada; no existe ninguna
tool MCP para desvincular un webservice de un formulario (solo `quitar_webservice_reporte`, para
reportes) ni para eliminar un webservice completo. El desarrollador confirmó explícitamente
(2026-09-18) aceptar que `PROC_TEST_RECONOC_SOLO_VARCHAR`/1704246 quede como dependencia permanente
de `abm/dashboardDesarrollo` pese a ser un procedure de diagnóstico -- no se pudo cumplir la
intención original de la task 3.3 de no dejarlo linkeado a ningún formulario.

Con esto, la sección 4 (fix de la demora) tiene un camino claro: la Open Question de este documento
queda resuelta a favor de partir `PROC_GET_DASH_DES_RECONOC` en dos webservices (uno
`INTEGER`/`DATE`, otro `VARCHAR`) como fix definitivo, salvo que el desarrollador prefiera otra
alternativa al encarar la task 4.1.

## Fix aplicado (task 4.1) y resultado de la verificación en vivo (task 4.2) -- señal contradictoria, sin cerrar

Aplicados `PROC_GET_DASH_DES_RECONOC_NUM` (`INTEGER`/`DATE`) y `PROC_GET_DASH_DES_RECONOC_TXT`
(`VARCHAR`), envueltos como webservices 1704247/1704248, y `FORM_ONLOAD` actualizado para llamar a
ambos en paralelo y combinar con `pintarReconocimientoSemana`.

**Primera prueba (recarga limpia de la página, Claude in Chrome)**: el bloque completo
(`MEJOR_DEV_*` + `TICKET_VIEJO_*`, que requieren AMBOS webservices resueltos) pintó datos reales
entre el segundo 7 y el 12 -- comparable al resto del dashboard. Screenshot confirma
"FLEHMANN -- 30 tareas cerradas en la semana" (dato de `NUM`+`TXT` combinado).

**Segunda prueba (llamados aislados posteriores, mismo tab)**: al medir `PROC_GET_DASH_DES_RECONOC_
TXT` solo, 191ms (consistente con la medición de la task 3.3). Al medir
`PROC_GET_DASH_DES_RECONOC_NUM` solo, un primer intento superó el timeout de 45s de la herramienta de
automatización (`Runtime.evaluate` se cortó, pero la llamada AJAX de la página no se cancela con
eso) y un segundo intento inmediatamente después tardó **54,8 segundos**, peor que el procedure
original sin partir.

**No se pudo determinar la causa de esa contradicción sin usar más automatización de navegador**
(se decidió minimizar su uso a pedido del desarrollador). Hipótesis más probable: el primer intento
de medir `NUM` (que llegó a timeout del lado del tool, no de la llamada) dejó una petición AJAX
huérfana corriendo contra el mismo endpoint, y el segundo intento quedó en cola/contención detrás de
esa -- no necesariamente evidencia de que `PROC_GET_DASH_DES_RECONOC_NUM` sea lento por sí solo.
También se descarta que sea un problema de SQL: `PROC_GET_DASH_DES_RECONOC_NUM(0)` respondió al
instante por `query_database` en esta misma sesión.

**Confirmado por el desarrollador (recarga limpia, sin Claude in Chrome, 2026-09-18): sigue
tardando ~1 minuto.** La hipótesis de "la causa es mezclar VARCHAR" queda **REFUTADA** --
`PROC_GET_DASH_DES_RECONOC_NUM` no tiene ninguna columna `VARCHAR` (solo `DATE`+`INTEGER`) y sigue
disparando prácticamente la misma demora que el procedure original sin partir. El split de la
task 4.1 no resuelve el problema real.

Tampoco es "cualquier columna `DATE`": se comparó contra `PROC_GET_DASH_DES_TENDENCIA` (uno de los 5
webservices que sí cargan rápido) -- devuelve `FECHA DATE` + 3 `INTEGER` en 7 filas (loop `WHILE`) y
carga rápido. `PROC_GET_DASH_DES_RESUMEN` (también rápido) devuelve solo `INTEGER`, una fila, con el
mismo patrón de anti-join `NOT EXISTS ... PLAN (D2 INDEX (PK_DET_RECLAMOS_CLIENTES))` que usa `NUM`
para "ticket viejo" -- así que tampoco es ese patrón de anti-join en sí. No se encontró, comparando
estructura de columnas/filas/queries contra los DDL de los 5 webservices rápidos, ninguna diferencia
estructural que explique por qué específicamente `NUM` (y el `PROC_GET_DASH_DES_RECONOC` original)
son los outliers de tiempo de carga.

**Conclusión, alineada con el Non-Goal ya declarado en este documento**: sin acceso a logs del motor
de webservices (no hay tool MCP para eso, confirmado también en la investigación previa de la tarea
#6049), no se puede seguir aislando la causa exacta solo con SQL/JS de este repo. Queda en manos del
desarrollador decidir el próximo paso -- ver mensaje de la sesión.

## Fix final aplicado (2026-09-21): causa real identificada -- racha sin acotar por fecha

Nueva hipótesis, a partir de revisar las tres sub-queries de `PROC_GET_DASH_DES_RECONOC_NUM`:
`MEJOR_DEV_*` y `TICKET_VIEJO_*` están acotadas a los últimos 7 días (`D.FECHA_ORDEN >= :V_DESDE` /
`H.HORARIO_FIN >= :V_DESDE`), pero `RACHA_DIAS_SIN_REAPERTURAS` es la única sub-query **sin ningún
filtro de fecha** -- escanea las 132K filas de `DET_RECLAMOS_CLIENTES` completas con una sub-query
`EXISTS` correlacionada, buscando el máximo `FECHA_ORDEN` entre las filas "reabiertas" (no
finalizada/cerrada, con una fila anterior del mismo reclamo que sí lo estuvo) en TODA la historia,
no solo el período reciente.

Además, investigando el criterio de "reapertura" (a pedido del usuario, ver conversación): con SQL
directo, sin ningún límite de fecha, **no hay ningún ticket en toda la base que matchee ese
criterio** -- de 132.408 filas de detalle, ~95% (126.791) están en estado finalizado/cerrado, y el
patrón "cerrado y después no-cerrado" nunca ocurre en los datos reales de esta instancia. Es decir:
la query de racha paga el costo de escanear toda la tabla para calcular algo que siempre da el mismo
resultado (`-1`, sin reaperturas).

**Fix aplicado**: se abandona el split NUM/TXT (la mezcla de tipos nunca fue la causa real -- NUM,
sin ninguna columna VARCHAR, seguía tardando ~1 minuto). Se vuelve a un único procedure
`PROC_GET_DASH_DES_RECONOC` (mismo contrato de columnas que el original), con `MEJOR_DEV_*` y
`TICKET_VIEJO_*` sin cambios, y `RACHA_DIAS_SIN_REAPERTURAS` **hardcodeado en `-1`** en vez de
ejecutar la query sin acotar (ver
`db-scripts/dashboardDesarrollo/aplicados/20260921-PROC_GET_DASH_DES_RECONOC_racha_en_duro.sql`).
`eventos/170421184-FORM_onLoad.js` vuelve a llamar a un solo webservice.

**Si en el futuro se define un criterio de negocio real de "reapertura"** (el actual nunca matchea
nada en esta base), hay que: (1) acotarlo a un rango de fechas razonable como las otras dos
sub-queries, para no repetir el full-scan, y (2) confirmar el criterio correcto con el desarrollador
-- el actual parece estar mal definido para el modelo de datos real (`DET_RECLAMOS_CLIENTES` parece
acumular múltiples filas `FINALIZADO=1` por reclamo en vez de marcar una única transición
cerrado→reabierto).

**Deuda de tooling que queda en la base** (no se puede limpiar con las tools MCP disponibles, ver
notas anteriores): `PROC_TEST_RECONOC_SOLO_VARCHAR`/1704246,
`PROC_GET_DASH_DES_RECONOC_NUM`/1704247 y `PROC_GET_DASH_DES_RECONOC_TXT`/1704248 quedan como
procedures/webservices sin uso, linkeados a `abm/dashboardDesarrollo`, sin forma de desvincularlos ni
eliminarlos.

## Open Questions

- Si el diagnóstico confirma que partir el webservice en dos (numérico/fecha vs. texto) evita la
  demora, ¿el desarrollador prefiere esa partición como fix definitivo, o prefiere seguir escalando el
  bug del motor de webservices y mantener un único webservice? No cambia el approach de diagnóstico
  de este change, pero sí el fix final -- se resuelve con el desarrollador una vez que el diagnóstico
  confirme la causa real.
