# Tasks

## 1. Hook anti-append

- [x] 1.1 Crear `.claude/hooks/bloquear-append-vfs.js` según design.md (lee JSON por stdin, detecta
      append con destino VFS en comandos `Bash`/`PowerShell`, exit 2 con mensaje en stderr, fail-open
      ante error). Verificación: `node --check .claude/hooks/bloquear-append-vfs.js` sin errores.
- [x] 1.2 Crear `.claude/hooks/bloquear-append-vfs.test.js` (sin dependencias, solo `node:assert` y
      `child_process`) que alimente el hook con un JSON por caso y verifique el exit code: bloquean
      (exit 2) `echo "// x" >> JK3-ADA/Forms/100385023-reasignar_articulos/eventos/100385023-FORM_SCRIPTS.js`,
      `cat nuevo.js >> eventos/100385023-FORM_SCRIPTS.js` con `cwd` dentro de `JK3-ADA/`,
      `Add-Content -Path Z:\DESARROLLO\Forms\...\x.js -Value "x"`, `"x" | Out-File Z:\...\x.js -Append`
      y `echo x | tee -a JK3-ADA/x.js`; pasan (exit 0) `echo x >> docs/explorations/notas.md`,
      `cmd 2>> /dev/null`, `cat a.js > JK3-ADA/.../x.js`, `grep -n cargarGrid JK3-ADA/.../x.js`,
      `Set-Content Z:\...\x.js "x"` y una entrada JSON inválida. Verificación:
      `node .claude/hooks/bloquear-append-vfs.test.js` termina con exit 0.
- [x] 1.3 Declarar el hook en `.claude/settings.json` (`hooks.PreToolUse`, matcher `Bash|PowerShell`,
      comando `node "$CLAUDE_PROJECT_DIR/.claude/hooks/bloquear-append-vfs.js"`) sin tocar el resto del
      archivo. Verificación: el JSON parsea (`node -e "JSON.parse(require('fs').readFileSync('.claude/settings.json'))"`)
      y `/hooks` en una sesión nueva lista el hook.

## 2. Regla en CLAUDE.md

- [x] 2.1 Agregar a "Reglas que son constantes en todos los formularios" de `CLAUDE.md` un ítem
      "Escritura sobre el VFS" con los puntos (a)-(d) del requirement "CLAUDE.md documenta la escritura
      segura de eventos" (append prohibido + motivo + incidente de `100385023-reasignar_articulos`;
      archivo completo + relectura en frío; recorte del salto de línea final; `relaciones_controles`
      antes de `crear_evento_*`, SELECTDATASET -> `onSelectItem`), mencionando que el hook lo bloquea y
      que requiere `node` en el PATH. Ajustar el ítem "Eventos" existente para que remita a este.
      Verificación: releer la sección y confirmar que los cuatro puntos están y que no se duplicó texto
      del ítem "Eventos".

## 3. Prueba integral

- [x] 3.1 En una sesión nueva de Claude Code abierta sobre la unidad virtual, pedir a un agente
      `echo "// x" >> JK3-ADA/Forms/<formulario de prueba>/eventos/<evento>.js` y confirmar que el harness
      lo bloquea con el mensaje; después pedir "agregá una función a FORM_SCRIPTS.js" del mismo
      formulario de prueba y confirmar que usa Edit/Write y relee. Usar un formulario de prueba, nunca
      `100385023-reasignar_articulos`. Verificación manual: el desarrollador confirma con captura o
      descripción de lo visto.
- [x] 3.2 Testing automatizado (Playwright): no aplica, el change no toca ningún formulario; la
      cobertura automatizada es `node .claude/hooks/bloquear-append-vfs.test.js` (task 1.2).
