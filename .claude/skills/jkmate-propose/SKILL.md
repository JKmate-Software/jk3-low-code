---
name: jkmate-propose
description: Arranca (o continúa) el flujo de propuesta de OpenSpec agregándole tres capas específicas de este repo de JKmate por encima del skill del plugin "openspec-propose": trazabilidad con el ticket de soporte si la propuesta viene de una exploración con jkmate-explore/openspec-explore, forzar que cualquier tarea de tasks.md que implique DDL o INSERT directo quede redactada como "escribir script en db-scripts/<Formulario>/pendientes/" en vez de asumir ejecución directa contra la base, y usar los skills del plugin convenciones-jkmate (firebird-conventions, jk3-javascript-conventions, netcore-conventions, flutter-conventions, agent-safety-conventions) como referencia real al redactar design.md/tasks.md en vez de inventar convenciones a mano. Usar siempre que el usuario pida "proponer un change", "armame la propuesta", "generá los artifacts de OpenSpec", o quiera pasar de una exploración ya hecha a una propuesta formal -- incluso si no menciona "jkmate-propose" ni "openspec-propose" explícitamente, porque el objetivo de este skill es justamente que /openspec-propose nunca se invoque "pelado" en este repo sin estas tres capas encima.
---

Este skill es una capa fina sobre el skill del plugin `openspec-propose`: no reimplementa nada del
flujo real (creación del change, resolución de schema, generación de artifacts vía CLI de OpenSpec),
solo le agrega tres cosas específicas de este repo antes/durante/después de invocarlo. Es el mismo
patrón que `jkmate-explore` aplica sobre `openspec-explore`.

## 1. Antes de invocar openspec-propose: rescatar el ticket si hay uno

Si esta propuesta viene de una exploración reciente (`jkmate-explore` / `openspec-explore`) que trajo
un ticket de JKmate, el número (`COD_RECLAMO`/`NRO_TICKET`) solo existe en el contexto de esa
conversación -- el flujo de `jkmate-explore` no lo persiste en ningún artifact. Si no lo capturás acá,
se pierde en cuanto el change se archive y ya no habrá forma de saber qué reclamo real lo originó.

- Revisá el contexto de la conversación: si en algún momento se trajo un ticket (brief con
  "## Ticket #\<numero\> -- \<título\>"), ese es tu número y título.
- Si no es evidente si hay ticket detrás (el usuario pidió la propuesta directo, sin pasar por
  exploración), preguntale: "¿Esta propuesta corresponde a algún ticket de soporte de JKmate? Si es
  así, pasame el número." No asumas que no hay ticket solo porque no se mencionó, pero tampoco repitas
  la pregunta si ya quedó claro en la conversación que no lo hay.
- Guardá el número (y el título si lo tenés) para el paso 3. Si no hay ticket, seguí igual -- es
  trazabilidad opcional, nunca bloqueante.

## 2. Ejecutar el flujo real

Invocá el skill `openspec-propose` (Skill tool) con el mismo nombre/descripción de change que dio el
usuario, como si hubiera escrito `/openspec-propose`. Dejá que ese skill haga lo suyo: crear el
change, resolver el schema y generar cada artifact (`proposal.md`, `specs/*.md`, `design.md`,
`tasks.md` en spec-driven). No dupliques su lógica ni te adelantes a escribir vos los artifacts --
las capas 3, 4 y 5 de abajo se aplican después, sobre lo que ese skill ya generó.

## 3. Después: inyectar la trazabilidad del ticket en proposal.md

Si en el paso 1 quedó un número de ticket, una vez que `openspec-propose` terminó y `proposal.md`
existe, agregale como primera línea del archivo (antes del primer encabezado, para no romper la
estructura de ningún schema):

```
**Ticket JKmate:** #<numero> -- <título breve del ticket, si lo tenés>

```

Si no hay ticket, no agregues nada -- no inventes un campo vacío.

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

## 5. Al redactar design.md/tasks.md: apoyate en convenciones-jkmate, no inventes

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

## 5.1 Si mientras redactás aparece algo que puede cambiar el alcance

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

## 6. Resultado final

Mostrá el resumen que ya da `openspec-propose` (artifacts creados, ubicación, próximo paso sugerido)
tal cual, sin recortarlo, y agregale al final -- no en su reemplazo -- estos puntos:

- Si se linkeó un ticket: "Ticket JKmate #\<numero\> agregado a proposal.md."
- Si se reescribió alguna tarea de BD: cuál(es) y por qué quedaron apuntando a
  `db-scripts/.../pendientes/`.
- Si se consultó alguna convención de `convenciones-jkmate`: mencionalo brevemente (ej. "tasks.md
  sigue la convención de naming de SP de firebird-conventions").

**Guardrails**
- No dupliques la lógica de `openspec-propose`: creación del change, resolución de schema y escritura
  de artifacts siguen siendo su responsabilidad exclusiva.
- El paso 1 (ticket) y el paso 5 (convenciones) son condicionales según el caso -- no los fuerces si
  no aplican, pero tampoco los saltees por asumir que no aplican sin chequear.
- El paso 4 (DDL/INSERT en tasks.md) es obligatorio siempre que exista una tarea de BD -- es una regla
  dura del repo (`CLAUDE.md`), no una sugerencia editorial.
- Respetá el "planning boundary" de `openspec-propose`: este skill tampoco implementa código ni
  ejecuta scripts, solo planifica.
