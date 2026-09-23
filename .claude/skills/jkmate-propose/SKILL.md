---
name: jkmate-propose
description: Arranca (o continúa) el flujo de propuesta de OpenSpec agregándole cinco capas específicas de este repo de JKmate por encima del skill del plugin "openspec-propose": prefijar el nombre del change con las iniciales del desarrollador (variable DEV_INITIALS de un .env gitignorado en la raíz del repo, ver .env.example) cuando esa variable está definida, trazabilidad con la tarea de desarrollador y/o el ticket de soporte que originaron el pedido (leyendo la tarea vía listar_tareas_desarrollador si el usuario da un número de tarea, o rescatando el ticket si la propuesta viene de una exploración con jkmate-explore/openspec-explore), forzar que cualquier tarea de tasks.md que implique DDL o INSERT directo quede redactada como "escribir script en db-scripts/<Formulario>/pendientes/" en vez de asumir ejecución directa contra la base -- clasificando además cada script de BD en una de tres ramas: DDL/DML destructivo sobre algo preexistente (ALTER/DROP/UPDATE/DELETE), que suma una task previa de respaldo del estado actual en db-scripts/<Formulario>/rollback/; datos de prueba o fixtures, que van a db-scripts/<Formulario>/datos-prueba/ y nunca pasan por confirmación ni llegan a aplicados/; y el resto (CREATE nuevo, INSERT de catálogo), que sigue yendo a pendientes/, correr el procedure JKMT_DONDE_SE_USA para dimensionar y clasificar por riesgo el impacto real en otros formularios/webservices/browsers/reportes cuando el change modifica (no crea) un SP/webservice/browser/reporte existente, y usar los skills del plugin convenciones-jkmate (firebird-conventions, jk3-javascript-conventions, netcore-conventions, flutter-conventions, agent-safety-conventions) como referencia real al redactar design.md/tasks.md en vez de inventar convenciones a mano. Usar siempre que el usuario pida "proponer un change", "armame la propuesta", "generá los artifacts de OpenSpec", pase un número de tarea de desarrollador para partir de ahí, o quiera pasar de una exploración ya hecha a una propuesta formal -- incluso si no menciona "jkmate-propose" ni "openspec-propose" explícitamente, porque el objetivo de este skill es justamente que /openspec-propose nunca se invoque "pelado" en este repo sin estas cinco capas encima.
---

Este skill es una capa fina sobre el skill del plugin `openspec-propose`: no reimplementa nada del
flujo real (creación del change, resolución de schema, generación de artifacts vía CLI de OpenSpec),
solo le agrega cinco cosas específicas de este repo antes/durante/después de invocarlo. Es el mismo
patrón que `jkmate-explore` aplica sobre `openspec-explore`.

## 1. Antes de invocar openspec-propose: reunir el contexto (tarea, ticket o texto libre)

Este change puede arrancar de tres fuentes distintas -- resolvé cuál aplica antes de seguir:

- **El usuario da un número de tarea de desarrollador** (`COD_ASIGNACION_JK3`, ej. "la tarea 5849",
  "arma la propuesta de la tarea 5849"): traela con la tool `listar_tareas_desarrollador` del MCP de
  tickets (`tickets-jkmate-mcp` / `mcp-tickets-jakemate`, según cuál esté conectado), pasando
  `IN_COD_ASIGNACION_JK3` con ese código. Esa tool busca dentro de las tareas de **un desarrollador
  puntual** (por defecto, si omitís `IN_COD_DESARROLLADOR`, busca solo entre las del usuario
  autenticado) -- si no sabés a quién pertenece la tarea, preguntale al usuario el
  `COD_DESARROLLADOR` (o el nombre, y resolvelo con `listar_desarrolladores`) antes de buscar; no
  asumas "mis tareas" en silencio. Pasá también un rango amplio en `FECHA_INICIO_D`/`FECHA_INICIO_H`
  (la tarea puede ser vieja) e `IN_TERMINADAS: true`, para no perderla por un filtro de fecha
  arbitrario.
  El campo `DESCRIPCION` de la tarea encontrada -- redactado por el skill `crear-tarea-dev` con su
  misma estructura (Resumen/Análisis/Objetivos/Fuera de alcance/Mockup del layout/Criterios de
  aceptación/Especificaciones técnicas/Referencias) -- es tu brief de contexto: usalo igual que
  usarías el brief que trae `jkmate-explore` de un ticket. Si la tarea trae `NRO_TICKET` no nulo,
  guardalo también -- no lo descartes, es trazabilidad adicional (paso 3).
- **El usuario menciona un ticket de soporte JKmate**, ya sea porque lo da directo o porque esta
  propuesta viene de una exploración reciente (`jkmate-explore` / `openspec-explore`) que ya lo trajo:
  el número (`COD_RECLAMO`/`NRO_TICKET`) solo existe en el contexto de esa conversación -- el flujo de
  `jkmate-explore` no lo persiste en ningún artifact. Revisá el contexto de la conversación: si en
  algún momento se trajo un ticket (brief con "## Ticket #\<numero\> -- \<título\>"), ese es tu número
  y título. Si no es evidente si hay ticket detrás, preguntale: "¿Esta propuesta corresponde a algún
  ticket de soporte de JKmate? Si es así, pasame el número."
- **Texto libre / descripción directa**: si no hay ni número de tarea ni ticket (ni en lo que dijo el
  usuario ni en el contexto de la conversación), trabajá directo con la descripción tal cual -- no
  fuerces ninguna de las dos búsquedas anteriores.

Si no es evidente cuál de las tres fuentes aplica, preguntale al usuario en vez de asumir -- pero no
repitas la pregunta si ya quedó claro en la conversación cuál es (o que no hay ninguna).

Guardá lo que encuentres (número de tarea, número de ticket, títulos/nombres) para el paso 3. Ambos
son trazabilidad opcional, nunca bloqueante -- si no hay ninguno, seguí igual.

## 2. Ejecutar el flujo real

Antes de invocar `openspec-propose`, fijate si existe un archivo `.env` (gitignorado) en la raíz del
repo con una variable `DEV_INITIALS` (ver `.env.example`). Si existe y trae un valor:

- Si el usuario ya dio un nombre de change en kebab-case, prefijalo como
  `<DEV_INITIALS>-<nombre-que-dio-el-usuario>` -- salvo que ya empiece con ese mismo prefijo (no lo
  dupliques si el usuario ya lo puso a mano).
- Si el usuario dio una descripción libre (sin nombre kebab-case explícito) o partiste de una tarea/
  ticket, dejá que `openspec-propose` derive el nombre kebab-case como hace normalmente y anteponele
  el prefijo `<DEV_INITIALS>-` al nombre final antes de pasarlo a `openspec new change "<name>"`.

Si no hay `.env` o `DEV_INITIALS` está vacío, seguí sin prefijo -- no bloquees el flujo por esto ni
se lo preguntes al usuario salvo que él mismo pida explícitamente nombrar el change con sus iniciales
y no encuentres de dónde sacarlas.

Invocá el skill `openspec-propose` (Skill tool) con ese nombre (prefijado o no, según lo anterior) --
como si el usuario hubiera escrito `/openspec-propose "<nombre>"`. Dejá que ese skill haga lo suyo:
crear el change, resolver el schema y generar cada artifact (`proposal.md`, `specs/*.md`, `design.md`,
`tasks.md` en spec-driven). No dupliques su lógica ni te adelantes a escribir vos los artifacts --
las capas 3, 4, 5 y 6 de abajo se aplican después, sobre lo que ese skill ya generó.

## 3. Después: inyectar la trazabilidad (tarea y/o ticket) en proposal.md

Si en el paso 1 quedó un número de tarea y/o de ticket, una vez que `openspec-propose` terminó y
`proposal.md` existe, agregale como primeras líneas del archivo (antes del primer encabezado, para
no romper la estructura de ningún schema) la(s) que corresponda:

```
**Tarea JKmate:** #<numero_tarea> -- <nombre de la tarea, si lo tenés>
**Ticket JKmate:** #<numero_ticket> -- <título breve del ticket, si lo tenés>

```

Incluí solo la(s) línea(s) para las que efectivamente tenés número -- puede haber solo tarea, solo
ticket, o ambas (una tarea leída en el paso 1 normalmente ya trae su propio `NRO_TICKET` asociado,
en cuyo caso van las dos). Si no hay ninguno de los dos, no agregues nada -- no inventes un campo
vacío.

## 4. Revisar tasks.md: ninguna tarea puede asumir ejecución directa de DDL/INSERT

Este repo tiene una regla dura (`CLAUDE.md`, sección "Seguridad de datos"): ningún DDL (crear/alterar
tabla, procedure, vista, trigger, índice) ni INSERT directo se ejecuta contra la base sin pasar antes
por un script en `db-scripts/<NombreFormulario>/pendientes/<nombre>.sql` y confirmación explícita del
desarrollador (ver `db-scripts/README.md`).

Una vez que `tasks.md` (o el artifact que contenga las tareas, según el schema) está escrito, releelo
buscando cualquier tarea que implique crear/alterar un objeto de base o insertar datos. Para cada una
que encuentres:

- Reescribí su redacción para que diga explícitamente "escribir el script en
  `db-scripts/<NombreFormulario>/pendientes/<nombre>.sql`" en vez de dar por sentado que se ejecuta
  directo.
- **Antes de escribirla, clasificá el script en una de tres ramas.** `db-scripts/<Formulario>/` tiene
  cuatro subcarpetas y no todas son etapas del mismo camino: la línea divisoria es *persiste vs
  descartable* (tabla completa en `db-scripts/README.md`). Esta clasificación se hace acá, al
  planificar — es mucho más barato que descubrirla cuando el `ALTER` ya corrió:

  1. **DDL destructivo** (`ALTER`/`DROP`/`CREATE OR ALTER` sobre un objeto que **ya existe**) o DML
     destructivo (`UPDATE`/`DELETE` sobre datos existentes) → además de la task del script, agregá
     **una task previa** de extraer el estado actual a
     `db-scripts/<Formulario>/rollback/<nombre>-rollback.sql`. Redactala con el método explícito
     (`isql -ch <charset> -x`, extracción byte-exacta) y con el "antes de tocar nada", porque el orden
     es lo único que hace que sirva. Si la base es `ISO8859_1` y el objeto tiene literales acentuados
     que se comparan contra datos, la task tiene que decir que el archivo se guarda en latin-1.
  2. **Datos de prueba** (fixtures para specs de Playwright, datos de humo, seeds de entorno de
     desarrollo) → la task apunta a `db-scripts/<Formulario>/datos-prueba/<nombre>.sql`, sin prefijo
     de fecha, idempotente, con el banner "NO EJECUTAR EN PRODUCCIÓN". Aclarale en la redacción que
     **no** entra en el flujo de confirmación-y-mover: nunca llega a `aplicados/`. No mandes estos
     scripts a `pendientes/` "por ahora" — ahí quedan colgados esperando una confirmación que no
     corresponde pedir.
  3. **Todo lo demás** (`CREATE` de un objeto nuevo, `INSERT` de catálogo) → `pendientes/` como
     siempre, con el `DROP`/`DELETE` inverso documentado en el encabezado del propio script, sin
     archivo aparte.

  Un `INSERT`/`UPDATE` de catálogo que el sistema necesita para funcionar (estados, tipos, colores)
  es rama 3 y termina en `aplicados/`, no rama 2 — que sea DML no lo vuelve descartable.
- `<NombreFormulario>` es el identificador del formulario tal cual, sin el prefijo del módulo (de
  `abm/consulta_de_comprobantes` es `consulta_de_comprobantes`, no `abm-consulta_de_comprobantes` ni
  `abm_consulta_de_comprobantes`) -- es el mismo identificador que ya venís usando como primer tramo
  del `<capability-path>` en `specs/<capability-path>/...` para este mismo change, así que reusalo en
  vez de inventar un formato nuevo. Si `proposal.md`/`Impact` y `tasks.md` terminan usando dos formas
  distintas del nombre del mismo formulario, es un bug de esta propuesta -- unificalo antes de dar el
  change por terminado.
- Si el change toca más de un formulario y no está claro dónde va el script, no lo asumas -- anotalo
  como pendiente de definir con el desarrollador (mismo criterio que `db-scripts/README.md` da para
  ese caso raro).
- No agregues una tarea nueva de "ejecutar el script" dando por hecho que el agente lo va a correr
  solo -- la ejecución queda siempre condicionada a la confirmación humana; eso es parte del flujo de
  apply, no de propose.

Si no hay ninguna tarea de BD en el change, no toques nada en este paso.

## 5. Si el change modifica (no crea) un SP/webservice/browser/reporte existente: dimensionar impacto con JKMT_DONDE_SE_USA

Una vez que `tasks.md` y la sección `Impact` de `proposal.md` dejan claro qué objetos toca el
change, revisá si alguno de los SP/webservice/browser/reporte involucrados es una **modificación**
de algo que ya existe (no una creación nueva). Si el change solo crea objetos nuevos, este paso no
aplica -- no hay consumidores previos que medir.

Por cada objeto existente que se modifica, corré `JKMT_DONDE_SE_USA` con la tool `query_database`
del MCP `jk3-*` conectado:

```sql
SELECT * FROM JKMT_DONDE_SE_USA(<PROCEDIMIENTO_IN>, <WEBSERVICE_IN>, <REPORTE_IN>, <BROWSER_IN>)
```

Pasá un solo parámetro según el tipo de objeto (`PROCEDIMIENTO_IN` para un SP, `WEBSERVICE_IN`,
`REPORTE_IN` o `BROWSER_IN`) y el resto en `NULL` -- no combines varios en la misma llamada. Es
búsqueda de texto (`CONTAINING`) sobre el código guardado, no dependencia estructural garantizada:
puede traer falsos positivos con nombres cortos/genéricos y solo ve la última versión de cada
evento -- tratalo como evidencia fuerte para la sección `Impact`, no como verdad absoluta.

Con cada consumidor que aparezca en el resultado (columnas `WEBSERVICE`, `PROCESO`,
`NOMBRE_FUNCION`, `CONTROL`, `BROWSER`, `REPORTE`):

- Agregalo a la sección `Impact` de `proposal.md`, aunque no estuviera contemplado en el alcance
  original del change -- no lo omitas por no haber sido mencionado por el usuario/ticket.
- Clasificale un riesgo según el tipo de cambio que sufre el objeto modificado (si el change
  combina varios tipos de cambio sobre el mismo objeto, usá el riesgo más alto de todos):

  | Tipo de cambio en el objeto modificado | Riesgo |
  |---|---|
  | Agregar parámetro de entrada | ALTO |
  | Quitar parámetro de entrada | ALTO |
  | Quitar campo de resultado (columna de salida) | ALTO |
  | Renombrar parámetro o campo de resultado | ALTO |
  | Cambiar tipo/dominio de un parámetro o campo existente | ALTO |
  | Agregar campo de resultado (columna nueva) | BAJO |
  | Cambiar solo lógica interna, misma firma (parámetros y campos iguales) | MEDIO |

- No hace falta pausar el flujo ni preguntarle al usuario por cada consumidor encontrado -- esto no
  es una ambigüedad de alcance (ver paso 6.1), es información de riesgo que se deja anotada en
  `Impact` (ej. "`FORM_X` (riesgo ALTO): usa `WEBSERVICE_Y`, que llama al SP modificado y pierde el
  campo `CAMPO_Z` que hoy lee") para que quede visible antes de implementar, no para bloquear la
  propuesta.

## 6. Al redactar design.md/tasks.md: apoyate en convenciones-jkmate, no inventes

El plugin `convenciones-jkmate` ya tiene resueltas las convenciones de este repo por dominio. Antes de
redactar una decisión de diseño o el texto de una tarea que caiga en alguno de estos ámbitos, invocá
el skill correspondiente (Skill tool) y usá su respuesta como referencia real en vez de decidir a
mano:

- Nombrar/diseñar un stored procedure, tabla o generador nuevo, definir el contrato de retorno, elegir
  tipo de dato -> `convenciones-jkmate:firebird-conventions`.
- Tareas que tocan JS de eventos, grillas, webservices, browsers o reportes de JK3 ->
  `convenciones-jkmate:jk3-javascript-conventions`.
- Tareas de código C#/.NET -> `convenciones-jkmate:netcore-conventions`.
- Tareas de código Dart/Flutter -> `convenciones-jkmate:flutter-conventions`.
- Dudas sobre qué requiere confirmación humana, manejo de secretos o alcance de una operación con
  efecto real -> `convenciones-jkmate:agent-safety-conventions`.

Si la propuesta no toca ninguno de estos dominios (por ejemplo, un change puramente de UI/layout), no
hace falta invocar ninguno -- no fuerces la consulta donde no aplica.

Con una consulta por dominio alcanza: no hace falta re-invocar el mismo skill de convenciones por
cada frase que escribas dentro de ese dominio, su respuesta sirve como referencia para todas las
decisiones de esa propuesta en ese ámbito. Volvé a consultarlo solo si aparece una decisión de ese
mismo dominio que la primera respuesta no cubrió (por ejemplo, ya resolviste el naming del SP pero
ahora tenés que decidir su clasificación público/privado).

## 6.1 Si mientras redactás aparece algo que puede cambiar el alcance

`openspec-propose` ya dice que una ambigüedad que cambiaría el alcance, el comportamiento observable
o los criterios de aceptación hay que resolverla con el usuario antes de escribir `tasks.md`, en vez
de asumir. En este repo eso incluye un caso concreto y frecuente: que al diseñar te cruces con un
control, webservice o browser que ya existe en el formulario y que podría solapar con lo que pide el
ticket/la propuesta (por ejemplo, un botón con un nombre parecido ya declarado en otra spec o en
`dependencias/dependencias.json`). No lo des por resuelto con una nota al pasar ni con una tarea de
"confirmar después" -- verificalo primero con evidencia real (el `AGENTS.md` del formulario, sus
specs ya archivadas, o una tool MCP como `obtener_estado_formulario`/`get_dependencies`) y, si después
de verificarlo sigue siendo ambiguo si hay que reusar lo existente o crear algo nuevo, es una
ambigüedad de alcance -- pausá y preguntale al usuario en vez de seguir escribiendo `tasks.md` con una
decisión tomada en silencio.

## 7. Resultado final

Mostrá el resumen que ya da `openspec-propose` (artifacts creados, ubicación, próximo paso sugerido)
tal cual, sin recortarlo, y agregale al final -- no en su reemplazo -- estos puntos:

- Si se linkeó una tarea y/o un ticket: "Tarea JKmate #\<numero\> / Ticket JKmate #\<numero\>
  agregado(s) a proposal.md" (según cuál corresponda).
- Si se reescribió alguna tarea de BD: cuál(es) y a qué subcarpeta quedaron apuntando
  (`pendientes/` o `datos-prueba/`), y si el change generó alguna task de respaldo previo en
  `rollback/` -- para que el desarrollador vea de entrada que hay un `ALTER` destructivo en juego.
- Si se consultó alguna convención de `convenciones-jkmate`: mencionalo brevemente (ej. "tasks.md
  sigue la convención de naming de SP de firebird-conventions").
- Si se corrió `JKMT_DONDE_SE_USA`: cuántos consumidores se agregaron a `Impact` y si alguno quedó
  marcado con riesgo ALTO -- para que no pase desapercibido en el resumen.

**Guardrails**
- No dupliques la lógica de `openspec-propose`: creación del change, resolución de schema y escritura
  de artifacts siguen siendo su responsabilidad exclusiva.
- El paso 1 (tarea/ticket) y el paso 6 (convenciones) son condicionales según el caso -- no los
  fuerces si no aplican, pero tampoco los saltees por asumir que no aplican sin chequear.
- El paso 4 (DDL/INSERT en tasks.md) es obligatorio siempre que exista una tarea de BD -- es una regla
  dura del repo (`CLAUDE.md`), no una sugerencia editorial.
- El paso 5 (impacto con `JKMT_DONDE_SE_USA`) es obligatorio siempre que el change modifique un
  SP/webservice/browser/reporte existente -- no es opcional ni depende de que el usuario lo pida.
- Respetá el "planning boundary" de `openspec-propose`: este skill tampoco implementa código ni
  ejecuta scripts, solo planifica.
