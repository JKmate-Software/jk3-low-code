---
name: jkmate-archive
description: >-
  Archiva un change de OpenSpec ya implementado en este repo JKmate: corre openspec-sync-specs y
  después openspec-archive-change en un solo flujo, avisa si quedan scripts en
  db-scripts/<Formulario>/pendientes/ sin aplicar, ofrece comentar o editar la tarea y comentar o
  cerrar el ticket asociados en proposal.md, y ofrece el commit y el push de solo ese change, siempre
  con confirmación. Usar ante "archivá / cerrá /
  dá por terminado el change", aunque no se nombre este skill.
---

Capa sobre `openspec-sync-specs` y `openspec-archive-change`: el merge de specs, los chequeos de
artifacts y tasks y el `mv` a `archive/` son suyos.

## 1. Resolver el change una sola vez

Usá el nombre que dio el usuario; si no, inferilo de la conversación, tomá el único change activo, o
corré `openspec list --json` y preguntá. Pasalo explícito a los dos skills para que no vuelvan a
preguntar.

## 2. Tarea y ticket asociados

Leé las líneas de trazabilidad de `proposal.md` (ver `.claude/skills/_shared/tickets-y-tareas.md`) y
guardalas para el paso 6. Si no están, no aplica: no preguntes.

## 3. Aviso de SQL pendiente

Los formularios del change son los primeros tramos de `specs/<capability-path>/` más las rutas
`db-scripts/<Formulario>/pendientes/...` citadas en `tasks.md` o `proposal.md`. Si en esos
`pendientes/` hay `.sql` (sobre todo los citados en `tasks.md`), avisá cuáles: archivado así, nadie
sabrá después si siguen esperando ejecución. `jkmate-apply` es quien los pasa a `aplicados/`.

Avisá también si un script destructivo del change que ya está en `aplicados/` no tiene su par en
`rollback/`. `datos-prueba/` nunca genera aviso.

Es una alerta, no un bloqueo: no muevas ni edites scripts, y si no hay nada pendiente, no digas nada.

## 4. Sincronizar

Invocá `openspec-sync-specs <name>` (Skill tool). Que no haya delta specs no es un error. Va siempre
antes del archive: `openspec-archive-change` solo *ofrece* sincronizar, y este repo espera que el sync
pase siempre.

## 5. Archivar

Invocá `openspec-archive-change <name>`. Va a encontrar los specs al día; dejá que haga su propia
re-verificación y que maneje con el usuario cualquier artifact o task incompleta.

## 6. Cerrar el loop con la tarea y el ticket

Solo si hay tarea o ticket y el archive terminó bien. Preguntá qué hacer y usá "Acciones sobre tareas
y tickets" de `_shared/tickets-y-tareas.md`:

- **Tarea:** comentar que el change quedó implementado y archivado, o editarla. Marcarla como
  terminada no tiene tool: queda manual.
- **Ticket:** comentarlo, cambiarle el estado, ambas cosas o nada.

Si el usuario no quiere tocarlos, no insistas.

## 7. Resultado

Al resumen de `openspec-archive-change` (sin recortarlo) sumale el aviso de SQL pendiente o de rollback faltante, si hubo, y
qué se hizo con la tarea y el ticket (comentado / editado / estado cambiado / sin acción / MCP no
disponible).

## 8. Commit

Ofrecé el commit y el push del change siguiendo `_shared/git-commit.md` (acción `archivar`). Rutas:

- `openspec/changes/archive/<fecha>-<name>/` y `openspec/changes/<name>/` (la ruta vieja, para que el
  `mv` quede registrado como borrado si estaba commiteada);
- `openspec/specs/<capability-path>/` por cada carpeta de `specs/` del change archivado (incluye el
  tramo del formulario, p. ej. `openspec/specs/cierre_caja/reporte-cierre-caja/`);
- los scripts de este change en `db-scripts/` (los mismos formularios del paso 3);
- los `.md` de `docs/` del ticket o del change (`docs/explorations/<ticket>-*`, validaciones,
  cotizaciones), si existen.
