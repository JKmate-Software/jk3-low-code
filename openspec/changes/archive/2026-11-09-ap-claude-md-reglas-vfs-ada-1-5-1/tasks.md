# Tasks

## 1. Escritura de eventos y append (J1, J2)

- [x] 1.1 En `CLAUDE.md`, sección "Escritura sobre el VFS":
  - Borrar el bullet "Nunca append por shell…", que incluye el incidente del 2026-10-01 y la mención a
    `bloquear-append-vfs.js`.
  - Borrar el bullet "El VFS recorta el salto de línea final…".
  - Agregar un bullet con el punto (b) del delta: con ADA ≥ 1.5.1 una diferencia de bytes es un cambio
    real, y los eventos con `\n` final aparecen 1 byte más largos que sus copias leídas con un ADA
    anterior (`databases/`, capturas, snapshots).
  - Mantener el bullet de "escribir completo y releer en frío" y el de `relaciones_controles`.
  - Verificar: `grep -n "append\|1 byte\|bloquear-append" CLAUDE.md` no devuelve la prohibición ni
    el gotcha viejo, y sí el aviso nuevo.
- [x] 1.2 Borrar `.claude/hooks/bloquear-append-vfs.js` y `.claude/hooks/bloquear-append-vfs.test.js`.
  En `.claude/settings.json`, quitar solo la entrada `bloquear-append-vfs.js` del `PreToolUse`
  `Bash|PowerShell`, sin tocar `permissions` ni el hook de git. Verificar:
  - `node -e "JSON.parse(require('fs').readFileSync('.claude/settings.json','utf8'))"` no falla.
  - `grep -rn "bloquear-append" --exclude-dir=archive --exclude-dir=workspace .` solo devuelve este
    change.
- [x] 1.3 Reemplazar a mano el `## Purpose` de `openspec/specs/flujo-agente/escritura-segura-vfs/spec.md`
  por el texto de design.md, decisión 6. Verificar releyendo el archivo: el `Purpose` ya no habla de
  append ni de una "barrera automática en el harness".

## 2. Git sobre la unidad virtual (J3)

- [x] 2.1 En `CLAUDE.md`, sección "Git — nunca a través de la unidad virtual":
  - Reescribir el motivo según design.md, decisión 5: el índice se corrompió el 2026-10-13 con un ADA
    anterior a 1.5.1, y con 1.5.1 `.git` no se ve en `Z:` y git falla con "not a git repository".
    Sacar "el mismo bug que rompe `npm install`".
  - Marcar el bullet de `git.ignoredRepositories` como "solo necesario con ADA < 1.5.1".
  - Mantener la regla de `git -C "<REPO_REAL_PATH>"` y la de no reparar índices corruptos.
  - Verificar releyendo la sección.
- [x] 2.2 En `.claude/hooks/bloquear-git-vfs.js`, cambiar el comentario (líneas 3-4) y el mensaje
  (líneas 13-14) para que no afirmen que WinFsp corrompe archivos hoy. El mensaje dice que git va
  contra la carpeta real (con ADA ≥ 1.5.1, `.git` no existe en `Z:`) y conserva la indicación de
  `git -C`. No se cambia la lógica de detección. Verificar con `node .claude/hooks/bloquear-git-vfs.test.js`;
  si el test compara el texto del mensaje, actualizarlo.
- [x] 2.3 En `README.md`:
  - "Flujo Git": aclarar que `windows.appendAtomically false` y el párrafo que lo justifica aplican
    solo con ADA < 1.5.1. Con 1.5.1 el append funciona y `.git` no se ve en `Z:`, y el ajuste queda
    como defensa inofensiva. Revisar también si la frase "Git no funciona sobre la unidad virtual
    (…ada-vfs#4)" sigue siendo correcta: ahora no funciona porque no hay repo. Ajustar la redacción
    si hace falta.
  - "Setup inicial": sacarle el "obligatorio" al paso 3 (`git.ignoredRepositories`) y la mención de la
    línea ~116. Pasa a "solo necesario con ADA < 1.5.1".
  - Verificar releyendo las secciones.
- [x] 2.4 En `tools/setup-entorno.ps1`, cambiar el `.SYNOPSIS`/`.DESCRIPTION` (líneas ~7 y ~14), el
  texto de `Aplicar` de `windows.appendAtomically` y el comentario de la sección 5b para que digan
  "solo necesario con ADA < 1.5.1". Los pasos siguen corriendo igual. Verificar con
  `powershell -ExecutionPolicy Bypass -File tools\setup-entorno.ps1 -SoloVerificar`: corre sin errores
  de parseo y muestra los textos nuevos.

## 3. Aviso de versión de ADA

- [x] 3.1 En `tools/setup-entorno.ps1`, junto al chequeo de `$adaExe` (sección de requisitos, línea
  ~355), leer `C:\jakemate\ADA_VFS\ada-release.json` y comparar su `version` con `[version]'1.5.1'`.
  - Si es menor, o si el archivo no existe o no se puede leer: `Aviso` diciendo que con ese ADA el
    append por shell sobre `Z:` borra código sin error y nada lo bloquea, y que hay que instalar el
    release ≥ 1.5.1.
  - Si es mayor o igual: `Ok "ADA <version>"`.
  - Nunca `Falla`.
  - Verificar con `-SoloVerificar` en esta máquina (1.5.1.8): sale `Ok`.
- [x] 3.2 En `CLAUDE.md`, sección "Qué es este repositorio" o "Escritura sobre el VFS", agregar una
  línea con la versión mínima: las reglas asumen ADA-JK3-FS ≥ 1.5.1, que se consulta con
  `Get-Content "C:\jakemate\ADA_VFS\ada-release.json"`. Verificar releyendo.

## 4. Integración

- [x] 4.1 `openspec validate ap-claude-md-reglas-vfs-ada-1-5-1 --strict` pasa.
- [x] 4.2 Repetir la búsqueda de J4 en `.claude/skills` y `docs/`: no hay referencias a las tools de
  Pedidos (`agregar_script_sql_pedido`, `*_pedido_formulario`, `*_archivo_pedido`) ni a
  `catalogo_jakemate`. Si aparece alguna, reportarla al desarrollador antes de seguir.
- [x] 4.3 Abrir una sesión nueva de Claude Code en el repo y correr con `Bash`
  `echo "// x" >> <scratchpad>/prueba.js`: no aparece mensaje de `bloquear-append-vfs`. Un
  `git status` con cwd en `Z:` sigue bloqueado por `bloquear-git-vfs` con el mensaje nuevo.

Testing automatizado (Playwright): no aplica. El change no toca formularios, solo documentación,
hooks y el script de setup.

## Workflow follow-up

- Archivar con `jkmate-archive`, que sincroniza el delta en `openspec/specs/flujo-agente/escritura-segura-vfs/spec.md`.
- En `workspace/analisis-ada-vfs-vs-jk3openspec.md`, marcar J1, J2 y J3 como resueltos por este change.
