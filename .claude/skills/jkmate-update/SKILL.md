---
name: jkmate-update
description: Actualiza un change de OpenSpec ya existente en este repo de JKmate agregándole una capa específica por encima del skill del plugin "openspec-update-change": si el change tiene una tarea de desarrollador y/o un ticket de soporte JKmate asociado (lo que jkmate-propose deja como "**Tarea JKmate:** #<numero>" y/o "**Ticket JKmate:** #<numero>" al principio de proposal.md) y la revisión recién aplicada cambia el alcance de forma material (se agregó/quitó/redefinió un objetivo, cambió qué queda fuera de alcance, cambiaron los criterios de aceptación, o cambió qué formulario(s) toca el change), ofrece -- sin forzar nunca -- reflejar ese cambio de alcance en la tarea de desarrollador ya cargada, usando el skill crear-tarea-dev. Usar siempre que el usuario pida "actualizar/revisar/modificar/corregir el change X", "cambié de idea sobre el alcance de X", "hay que ajustar la propuesta de X", o quiera reconciliar los artifacts de un change ya existente con una nueva decisión -- incluso si no menciona "jkmate-update" ni "openspec-update-change" explícitamente, porque el objetivo de este skill es justamente que /openspec-update-change nunca corra "pelado" en este repo y un cambio de alcance real se pierda sin que la tarea del desarrollador que ya está trabajando en eso se entere.
---

Este skill es una capa fina sobre el skill del plugin `openspec-update-change`: no reimplementa nada
de su lógica real (selección del change, lectura de `openspec status --change ... --json`, lectura y
reconciliación entre artifacts, confirmación y escritura artifact por artifact), solo le agrega una
cosa específica de este repo antes/después de invocarlo. Es el mismo patrón que `jkmate-apply` aplica
sobre `openspec-apply-change`, `jkmate-propose` sobre `openspec-propose` y `jkmate-archive` sobre
`openspec-sync-specs`/`openspec-archive-change`.

## 1. Resolver el change una sola vez

Si el usuario dio un nombre, usalo. Si no, resolvelo vos acá (inferirlo de la conversación, auto-
seleccionar si hay un solo change activo, o `openspec list --json` y preguntar si es ambiguo) --
**antes** de invocar `openspec-update-change`. Los pasos 2 y 4 de abajo necesitan saber qué change es
para leer `proposal.md`/`design.md` antes y después de la revisión, y si dejás que
`openspec-update-change` resuelva el nombre por su cuenta el usuario puede terminar confirmando el
mismo change dos veces. Una vez resuelto, pasale el nombre explícito en el paso 3 -- para
`openspec-update-change` equivale a que el usuario ya haya escrito `/openspec-update-change <name>`,
así que no vuelve a preguntar.

## 2. Antes de actualizar: tarea/ticket asociado y snapshot del alcance

Este paso es la preparación para poder juzgar, después de la revisión, si el alcance cambió de verdad.

- **Tarea y/o ticket:** si este change vino de `jkmate-propose`, su `proposal.md` puede tener como
  primeras líneas del archivo `**Tarea JKmate:** #<numero> -- <nombre>` y/o
  `**Ticket JKmate:** #<numero> -- <título>` (`jkmate-propose` deja la(s) que haya). Leé las que estén
  y guardá los números (y nombre/título) para los pasos 5-6. Tener acá el número de tarea es lo que
  importa: evita tener que preguntárselo al usuario en el paso 6. Si no aparece ninguna de las dos
  líneas, el change no tiene tarea ni ticket asociado -- no es un error ni algo para preguntarle al
  usuario, simplemente los pasos 4-6 no aplican y podés saltar directo al resultado final después
  del paso 3.
- **Snapshot de alcance:** solo si hay tarea y/o ticket (si no hay ninguno, no vale la pena guardar
  nada). Guardá el contenido actual de las secciones de `proposal.md` que definen alcance --
  objetivos/goals, qué queda fuera de alcance, criterios de aceptación -- y, si `design.md` existe,
  sus decisiones relevantes. Es la única forma de comparar después qué cambió realmente en el paso 4;
  sin esta foto previa, "cambió el alcance" se vuelve una impresión sin base concreta.

## 3. Ejecutar el flujo real

Invocá el skill `openspec-update-change` (Skill tool) con el nombre de change resuelto en el paso 1,
como si el usuario hubiera escrito `/openspec-update-change <name>`. Dejalo hacer todo lo suyo: leer
los artifacts, entender el pedido, reconciliar en ambas direcciones, y confirmar y escribir cada
revisión artifact por artifact con el usuario. No dupliques su lógica ni te adelantes a escribir vos
ninguna revisión -- los pasos 4, 5 y 6 de abajo se aplican después, sobre lo que ese skill ya haya
revisado (o no, si el usuario rechazó todo).

## 4. Después: juzgar si el alcance cambió de forma material

Si en el paso 2 no había ni tarea ni ticket, saltá directo al paso 7 -- no hace falta evaluar nada de
esto.

Si había tarea y/o ticket, comparná la snapshot del paso 2 contra el estado actual de esas mismas
secciones.
Contá como cambio **material** de alcance:

- Se agregó, se quitó o se redefinió un objetivo/goal.
- Cambió qué queda explícitamente fuera de alcance.
- Se agregó, quitó o cambió sustancialmente un criterio de aceptación.
- Cambió qué formulario(s) u objeto(s) JK3 toca el change.

**No** cuenta como material (no dispares el paso 5 solo por esto):

- Fixes de redacción, tipeo, o formato.
- Aclaraciones que no cambian el comportamiento esperado.
- Reordenamiento de contenido sin cambio real.
- Correcciones que ya estaban implícitas en el alcance original.

Si `openspec-update-change` no aplicó ninguna revisión (el usuario rechazó todo, o ya estaba
coherente), no hay cambio de alcance que evaluar -- saltá al paso 7.

## 5. Si el cambio es material y hay tarea y/o ticket: ofrecer, nunca forzar

Preguntale al usuario si quiere reflejar este cambio de alcance en la tarea de desarrollador ya
cargada (la del número que guardaste en el paso 2, si había `**Tarea JKmate:**`; o "la tarea cargada
para el ticket #\<numero\>" si solo había ticket). Es una oferta puntual, no una acción automática --
el mismo criterio que ya aplican `jkmate-archive` (comentar/cerrar el ticket) y `crear-tarea-dev`
(`crear_tarea`) para cualquier acción visible para otra persona. Mostrale un resumen breve de qué
cambió (antes vs. después) para que pueda decidir con contexto real, no en abstracto.

Si el usuario prefiere no tocar la tarea, no insistas -- seguí directo al paso 7 sin más acción.

## 6. Si el usuario acepta: reflejarlo con crear-tarea-dev

`crear-tarea-dev` (`.claude/skills/crear-tarea-dev/SKILL.md`) solo tiene documentado el flujo de
**crear** una tarea nueva vía `crear_tarea` -- no un flujo de modificar una tarea ya existente. Antes
de asumir cuál de las dos cosas corresponde acá:

- Si ya tenés el número de tarea desde el paso 2 (`**Tarea JKmate:**` en `proposal.md`), usalo
  directo -- no le preguntes al usuario un código que ya tenés. Solo si en el paso 2 únicamente había
  ticket (sin `**Tarea JKmate:**`, típicamente una propuesta de antes de este ajuste), preguntale al
  usuario si tiene el código/identificador de la tarea ya cargada que corresponde actualizar.
- Buscá entre las tools realmente conectadas en este momento del MCP `mcp-tickets-jakemate` (o
  `tickets-jkmate-mcp`) si existe alguna tool de modificación/actualización de una tarea existente.
  No asumas su nombre de memoria ni reuses a ciegas el de otra tool del mismo MCP -- revisá su firma
  antes de llamarla, mismo criterio que ya aplica `jkmate-archive` para las tools de comentar/cerrar
  ticket.
  - Si aparece: mostrale al usuario el resumen exacto del cambio de alcance que le vas a mandar y
    confirmá antes de llamarla.
  - Si no aparece ninguna tool de modificación: decíselo con claridad al usuario. Ofrecele como
    alternativa (a) agregar el cambio de alcance como comentario sobre la tarea existente, si hay una
    tool de comentario disponible, o (b) crear una tarea nueva de seguimiento vinculada al mismo
    ticket con el flujo normal de `crear-tarea-dev` (Skill tool). En cualquiera de las dos, dejá
    explícito que es una acción **distinta** de "editar la tarea ya cargada" -- un comentario nuevo o
    una tarea nueva, no una edición de la original -- y solo procedé si el usuario confirma esa
    alternativa puntual.
- Si el MCP no está conectado o pide autorización en esta sesión, decíselo al usuario y seguí sin
  bloquear nada -- la actualización del change ya se completó igual en el paso 3; esto queda como
  pendiente manual.
- Nunca digas que "se actualizó la tarea" si en los hechos lo que se hizo fue crear una tarea nueva o
  agregar un comentario -- sé preciso sobre qué acción real se tomó, es información que el usuario
  necesita para no confundirse sobre el estado real del trabajo asignado.

## 7. Resultado final

Mostrá el resumen que ya da `openspec-update-change` (artifacts revisados, revisiones rechazadas,
próximo paso sugerido) tal cual, sin recortarlo, y agregale al final -- no en su reemplazo:

- Si había tarea y/o ticket: si el cambio de alcance se consideró material o no, en una frase (y por
  qué).
- Si se ofreció reflejarlo en la tarea: qué se hizo -- usuario prefirió no tocarla / tool de
  modificación usada / comentario agregado / tarea nueva de seguimiento creada / no había ninguna tool
  disponible.
- Si no había ni tarea ni ticket, no hace falta agregar nada de esto.

**Guardrails**
- No dupliques la lógica de `openspec-update-change`: selección de change, lectura de `openspec
  status`, reconciliación entre artifacts y la escritura confirmada artifact por artifact siguen
  siendo su responsabilidad exclusiva.
- Nunca forcés la reflexión del cambio de alcance en la tarea -- siempre es una oferta con
  confirmación explícita, nunca una acción automática.
- Nunca asumas el nombre de una tool de modificación de tarea sin verificarla primero entre las tools
  realmente conectadas del MCP en ese momento.
- Nunca digas que se "actualizó" una tarea existente si en los hechos se creó una tarea nueva o se
  agregó un comentario -- precisión sobre la acción real tomada, siempre.
- Si no hay tarea ni ticket asociado al change, no hace falta evaluar materialidad de alcance ni
  ofrecer nada -- seguí directo al resultado de `openspec-update-change`.
- Respetá el "planning boundary" de `openspec-update-change`: este skill tampoco edita código.
