# Design

## Context

El motivo está en proposal.md, en "Why". Las decisiones de qué quitar y qué conservar las tomó el
desarrollador el 2026-11-09, con el release 1.5.1.8 instalado en todo el equipo.

Hay dos hooks `PreToolUse` en `.claude/settings.json` sobre `Bash|PowerShell`: el de append y el de git.
Solo se retira el de append.

## Goals / Non-Goals

**Goals:**
- Que ninguna regla del repo afirme un comportamiento del VFS que el release 1.5.1 corrigió.
- Que quien todavía tenga un ADA viejo tenga una señal clara, porque la protección automática del
  append desaparece.

**Non-Goals:**
- Adelgazar `CLAUDE.md` delegando reglas de plataforma al `AGENTS.md` de ADA (N7 completo).
- Cambiar `playwright/README.md` o los avisos sobre `npm install` en `Z:`.

## Decisions

1. **Se retira el hook anti-append y se quita la regla escrita.** Alternativa descartada: mantenerlo
   como buena práctica. Con el append real, el hook bloquearía un comando que funciona. La protección
   que importa sigue en pie: reescribir completo y releer en frío, porque la compilación no detecta
   código perdido.
2. **El hook de git se mantiene; solo cambia el motivo documentado.** Con ADA ≥ 1.5.1, git desde
   `Z:` falla con "not a git repository". El hook da un mensaje más claro, que apunta a
   `git -C "<REPO_REAL_PATH>"`. No se toca su lógica de detección ni su mensaje, salvo que el mensaje
   mencione corrupción del índice como hecho actual. Ajuste en implementación (ok del desarrollador,
   2026-11-09): el hook importaba `segmentos` y `tokens` de `bloquear-append-vfs.js`; se copiaron sin
   cambios dentro de `bloquear-git-vfs.js` para poder borrar el hook de append.
3. **`git.ignoredRepositories` y `windows.appendAtomically false` se marcan, no se borran.** Son
   inofensivos con el release nuevo y siguen protegiendo a quien quede con un ADA viejo. En
   `setup-entorno.ps1` los pasos siguen corriendo; solo cambian los comentarios y textos ("solo
   necesario con ADA < 1.5.1"). Alternativa descartada: saltearlos según la versión de ADA. Suma
   lógica y no aporta, porque no hacen daño.
4. **Aviso de versión de ADA en `setup-entorno.ps1`.** Lee `C:\jakemate\ADA_VFS\ada-release.json`
   (campo `version`). Si la versión es anterior a 1.5.1, o el archivo no existe, emite un `Aviso`: sin
   el hook anti-append, el append por shell borra código sin error con ese ADA. No falla, porque la
   versión de ADA no impide el resto del setup.
5. **La frase de WinFsp y `npm install` en `CLAUDE.md`** se reescribe en términos de hechos
   confirmados: el índice se corrompió el 2026-10-13 con ADA < 1.5.1, y con 1.5.1 `.git` no se ve
   en `Z:`. Ya no se dice que es "el mismo bug que rompe `npm install`".
6. **`Purpose` de la spec:** un delta no puede cambiarlo, así que se edita a mano en
   `openspec/specs/flujo-agente/escritura-segura-vfs/spec.md` como task. Queda algo como: "Evita que
   un agente pierda código al reescribir eventos del VFS de JK3 o cree eventos que el tipo de control
   no admite, mediante reglas escritas en `CLAUDE.md`."

## Risks / Trade-offs

- [Una máquina con ADA < 1.5.1 queda sin el bloqueo del append] → El aviso de `setup-entorno.ps1` y
  la mención de la versión mínima en `CLAUDE.md`. El desarrollador confirmó que todo el equipo tiene
  1.5.1.
- [Los diffs muestran eventos 1 byte más largos sin que nadie los editara] → El aviso de J1 en
  `CLAUDE.md`, que el delta de la spec exige.
- [`.claude/settings.json` tiene permisos locales acumulados en `allow`] → La task solo quita la
  entrada del hook y no toca `permissions`.
