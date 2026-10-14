# Design

## Context

Ver proposal.md - Why. El repo se usa desde dos lugares: el clon físico en disco (sin `JK3-ADA/`
montado) y la unidad virtual de WinFsp (`Z:\DESARROLLO`), donde `JK3-ADA/Forms|Reportes|Plantillas`
son proyección de la BD. `.claude/settings.json` está versionado y hoy no declara hooks. El agente
usa tanto `Bash` (Git Bash) como `PowerShell`. `node` ya está disponible en las máquinas (lo usa
`playwright/`); Python no está garantizado.

## Goals / Non-Goals

**Goals:**
- Barrera determinística: no depender de que el agente lea o recuerde una regla.
- Cero falsos positivos sobre escrituras completas y appends fuera del VFS.

**Non-Goals:**
- Parsear shell de forma completa (subshells, variables expandidas, `eval`). Se cubren las formas
  literales que usa un agente en la práctica.
- Bloquear appends hechos por procesos que no pasan por las tools `Bash`/`PowerShell` del agente
  (editores, scripts del desarrollador).

## Decisions

- **Hook `PreToolUse` en vez de skill.** Un skill depende de dispararse por su description; el criterio
  de aceptación de #6219 ("un agente nuevo no usa append") solo se garantiza si el harness intercepta el
  comando. La regla en `CLAUDE.md` sigue haciendo falta para explicar el porqué y el procedimiento
  correcto (y para los casos que el hook no ve, como Edit parciales sobre una copia desactualizada).
  Alternativa descartada: skill `ada-vfs-conventions` (propuesta original de la tarea).
- **Script Node versionado** en `.claude/hooks/bloquear-append-vfs.js`, invocado como
  `node .claude/hooks/bloquear-append-vfs.js` (ruta relativa al proyecto vía `$CLAUDE_PROJECT_DIR`).
  Lee el JSON del hook por stdin (`tool_name`, `tool_input.command`, `cwd`). Alternativas descartadas:
  PowerShell (arranque lento en cada comando, distinto entre 5.1 y 7) y Python (no instalado).
- **Detección por expresiones regulares sobre el comando**, separando por `;`, `&&`, `||`, `|` y saltos
  de línea:
  - Bash: `\d*>>\s*<destino>` y `tee` con `-a`/`--append`.
  - PowerShell: `Add-Content` / `ac` (destino en `-Path`/`-LiteralPath` o primer argumento posicional),
    `Out-File ... -Append`, `>>`.
  - Un destino es VFS si, normalizado (`\` -> `/`, minúsculas, sin comillas), contiene el segmento
    `/jk3-ada/` o empieza con `jk3-ada/`, o empieza con `z:` (o `/z/` en Git Bash); o si es relativo y
    el `cwd` del hook cumple esa misma condición.
- **Bloqueo con exit code 2** y mensaje en stderr (el harness lo devuelve al agente como motivo). El
  mensaje nombra el motivo, el incidente y la forma correcta (Edit/Write del archivo completo + relectura).
- **Fail-open**: si el JSON no se puede parsear o el script tira una excepción, sale con 0. Un hook roto
  no debe dejar al agente sin shell; el riesgo residual lo cubre la regla de `CLAUDE.md`.
- **Matcher** `Bash|PowerShell` en un solo bloque `PreToolUse`.

## Risks / Trade-offs

- [Formas no literales: `f=JK3-ADA/x.js; echo x >> $f`] -> no se detectan; lo cubre la regla de
  `CLAUDE.md`. Si aparece un caso real, se agrega al script.
- [Falso positivo: un `>>` dentro de un string, p. ej. `echo "a >> JK3-ADA/b"`] -> aceptable: el agente
  recibe el mensaje y reescribe; nunca hay pérdida de datos por bloquear de más.
- [Desarrollador sin `node` en el PATH] -> el hook falla al arrancar y el harness lo trata como error
  no bloqueante; queda la regla escrita. Se documenta en `CLAUDE.md`.
- [Latencia de un `node` por cada comando de shell] -> ~50 ms; aceptable.

## Migration Plan

Entra con el pull del repo; no requiere pasos manuales. Rollback: quitar el bloque `hooks` de
`.claude/settings.json`. Cuando ada-vfs (#6317) soporte o rechace el append con error, se puede evaluar
retirar el hook.
