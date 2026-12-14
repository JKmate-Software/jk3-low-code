# Commit de un change (jkmate-propose / jkmate-archive)

Cada desarrollador puede tener varios changes abiertos a la vez: el commit lleva **solo las rutas de
este change**, y nada se ejecuta sin el ok del desarrollador.

## Carpeta real del repo, nunca `Z:`

Los skills suelen correr con la sesión en la unidad virtual (`Z:\<Instancia>`), que proyecta en vivo
la carpeta real del repo. Git nunca pasa por `Z:` (ver "Git — nunca a través de la unidad virtual" en
`CLAUDE.md`), pero no hace falta salir de la sesión: todo comando va con `git -C "<carpeta real>"`.
Lo escrito por `Z:` ya está en la carpeta real y git lo ve.

La carpeta real sale de `REPO_REAL_PATH` en `.env` (raíz del repo, gitignorado; ver `.env.example`):

- Definida, no vacía y que **no** empieza con `Z:` (ni `/z/`): usarla.
- Falta, vacía o apunta a `Z:`: no corras git. Dejale al desarrollador los comandos de abajo listos
  para pegar en una terminal abierta en la carpeta real, y sugerile completar `REPO_REAL_PATH`.

Nunca la adivines (ni desde `git rev-parse --show-toplevel`, que corrido desde `Z:` ya es el problema).
El hook `.claude/hooks/bloquear-git-vfs.js` bloquea igual cualquier git que caiga en `Z:`.

## Rutas

Las define cada skill. Antes de usarlas, quedate solo con las que existen en disco o que git conoce
(`git -C "<real>" ls-files -- <ruta>` no vacío): una ruta que no matchea nada hace fallar `git add`.
Las rutas van relativas a la raíz del repo, con `/`.

Scripts de BD: `db-scripts/` está organizado por formulario, no por change, y la misma carpeta tiene
scripts de otros changes. **Nunca agregues una carpeta `db-scripts/<Formulario>/` entera**: solo los
archivos de este change:

- `pendientes/` y `datos-prueba/`: los citados en `tasks.md` o `proposal.md`;
- `aplicados/`: los que tienen `Change: <name>` en el encabezado (`grep -l "Change: <name>"`), más
  los citados en `tasks.md`;
- `rollback/`: el par `<...>-rollback.sql` de cualquiera de los anteriores.

Si un archivo pasó de `pendientes/` a `aplicados/` y la versión en `pendientes/` estaba commiteada,
incluí también la ruta vieja para que el movimiento quede registrado como borrado.

Nunca: nada de `JK3-ADA/` ni `databases/` (gitignorados, pero no los fuerces), ni archivos de otros
changes.

## Mensaje

Con la trazabilidad de `proposal.md` (ver la skill `jkmate-tickets-ciclo`), `<accion>` = `proponer` o
`archivar`:

- con ticket: `Ticket <n>: <accion> <name>`;
- sin ticket, con tarea: `Tarea <n>: <accion> <name>`;
- sin ninguno: `<Accion> <name>`.

Sumale las líneas de atribución que pida el entorno, si las hay.

## Pasos

1. Mostrá `GIT_OPTIONAL_LOCKS=0 git -C "<real>" status --short -- <rutas>` y el mensaje. Si no hay
   nada que commitear, decilo y terminá.
2. Con el ok: `git -C "<real>" add -A -- <rutas>` y `git -C "<real>" commit -m "<mensaje>" -- <rutas>`
   (con las rutas explícitas no entra nada más, aunque haya otros archivos en stage).
3. Ofrecé el push aparte: `git -C "<real>" push`. Necesita otro ok.
4. Lo que quede sin commitear en `openspec/`, `db-scripts/` o `docs/` es de otros changes o suelto:
   listalo aparte (`GIT_OPTIONAL_LOCKS=0 git -C "<real>" status --short -- openspec db-scripts docs`)
   y no lo toques.

Si el desarrollador dice que no, no insistas. Si git falla con un índice corrupto, no lo repares:
seguí lo que dice `CLAUDE.md`.
