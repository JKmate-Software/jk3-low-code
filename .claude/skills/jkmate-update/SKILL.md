---
name: jkmate-update
description: >-
  Revisa un change de OpenSpec existente en este repo JKmate sobre openspec-update-change y, si el
  change tiene tarea de desarrollador o ticket asociado en proposal.md y la revisión cambió el alcance
  de forma material (objetivos, fuera de alcance, criterios de aceptación o formularios tocados),
  ofrece reflejarlo en la tarea editándola o comentándola. Usar ante "actualizá / revisá / corregí el
  change X", "cambié de idea sobre el alcance de X", o para reconciliar los artifacts con una decisión
  nueva, aunque no se nombre este skill.
---

Capa sobre `openspec-update-change`: la lectura del status, la reconciliación entre artifacts y la
escritura confirmada artifact por artifact son suyas. Este skill tampoco edita código.

## 1. Resolver el change una sola vez

Usá el nombre que dio el usuario; si no, inferilo de la conversación, tomá el único change activo, o
corré `openspec list --json` y preguntá. Pasalo explícito a `openspec-update-change` para que no vuelva
a preguntar.

## 2. Tarea/ticket y foto del alcance

Leé las líneas de trazabilidad de `proposal.md` (ver `.claude/skills/_shared/tickets-y-tareas.md`). Si
no hay ninguna, hacé el paso 3 y terminá con su resumen: el resto no aplica.

Si hay, guardá el contenido actual de las secciones de alcance de `proposal.md` (objetivos, fuera de
alcance, criterios de aceptación) y las decisiones relevantes de `design.md`. Es la base para comparar
en el paso 4.

## 3. Revisión

Invocá `openspec-update-change <name>` (Skill tool) y dejá que haga todo su flujo.

## 4. ¿Cambió el alcance de forma material?

Si no se aplicó ninguna revisión, no. Si se aplicó, compará contra la foto del paso 2.

- **Material:** se agregó, quitó o redefinió un objetivo; cambió lo que queda fuera de alcance; cambió
  sustancialmente un criterio de aceptación; cambiaron los formularios u objetos JK3 que toca.
- **No material:** redacción, formato, reordenamiento, aclaraciones que no cambian el comportamiento o
  correcciones que ya estaban implícitas.

## 5. Ofrecer reflejarlo en la tarea

Si fue material, mostrá un resumen antes/después y preguntá si quiere reflejarlo en la tarea. Si solo
había ticket, pedí el `COD_ASIGNACION_JK3` de la tarea cargada para ese ticket. Con su ok, una de dos
(ver "Acciones sobre tareas y tickets" de `_shared/tickets-y-tareas.md`):

- **Editar** con `editar_tarea`: partí de la `DESCRIPCION` actual, respetando la estructura de
  `crear-tarea-dev`, y mostrá la versión nueva completa o el diff por sección.
- **Comentar** con `agregar_comentario_tarea`: el resumen antes/después, sin tocar la descripción.

Si no quiere, no insistas.

## 6. Resultado

Al resumen de `openspec-update-change` (sin recortarlo) sumale, si había tarea o ticket: si el cambio
fue material (y por qué, en una frase) y qué se hizo (editada / comentada / sin acción / MCP no
disponible).
