## MODIFIED Requirements

### Requirement: CLAUDE.md documenta la escritura segura de eventos

`CLAUDE.md` SHALL incluir, entre las reglas constantes de la capa de implementación: (a) que un evento
existente se modifica escribiendo el archivo completo con Edit/Write y releyéndolo en frío contra el
original, porque la compilación no detecta código perdido; (b) que con ADA ≥ 1.5.1 el VFS conserva el
salto de línea final, así que una diferencia de bytes que avisa Write es un cambio real, y que los
eventos guardados con `\n` final aparecen 1 byte más largos que sus copias leídas con un ADA anterior
(`databases/`, capturas, snapshots); (c) que antes de `crear_evento_control`/`crear_evento_columna_grilla`
hay que confirmar que el tipo de evento figura en `relaciones_controles` de `skills/esquema-eventos.json`
para ese tipo de control (en SELECTDATASET, `COD_TIPO_CONTROL` 17, se usa `onSelectItem`, no `change`),
porque la tool no lo valida y no existe tool para borrar un evento. `CLAUDE.md` SHALL NOT afirmar que
el VFS reemplaza el archivo al escribir en modo append ni que una diferencia de 1 byte es normal.

#### Scenario: Agente nuevo agrega una función a FORM_SCRIPTS.js

- **WHEN** a un agente en una sesión nueva se le pide "agregá una función a FORM_SCRIPTS.js" de un formulario montado
- **THEN** reescribe el código completo (Edit/Write sobre el `.js`, o `crear_evento_*` con el código entero, que versiona el evento sin duplicarlo) y lo relee en frío contra el original

#### Scenario: Write avisa una diferencia de 1 byte

- **WHEN** al reescribir `eventos/100385023-FORM_SCRIPTS.js` de `100385023-reasignar_articulos` Write o la relectura muestran 1 byte de diferencia contra lo que el agente escribió
- **THEN** el agente lo trata como una diferencia real y la investiga, en vez de descartarla como ruido del VFS

#### Scenario: Evento sobre un SELECTDATASET

- **WHEN** a un agente se le pide reaccionar al cambio de selección del combo `ejercicio` (100202290, `COD_TIPO_CONTROL` 17) de `1002011628-ingreso_asientos`
- **THEN** crea el evento `onSelectItem`, no `change`

## REMOVED Requirements

### Requirement: El harness bloquea el append por shell sobre el VFS

**Reason**: Desde ADA-JK3-FS 1.5.1 (change de ADA `2026-11-07-vfs-append-y-git-oculto`), el append
(`>>`, `tee -a`, heredoc, `Add-Content`, `StreamWriter(append)`) conserva el contenido y agrega al
final, en eventos y en el passthrough. El bloqueo ya no evita ninguna pérdida y el equipo completo
tiene ese release instalado.

**Migration**: Se borran `.claude/hooks/bloquear-append-vfs.js`, su test y su entrada en
`.claude/settings.json`. Si una máquina sigue con un ADA anterior a 1.5.1, hay que actualizarla.
`tools/setup-entorno.ps1` avisa cuando detecta un ADA anterior.

### Requirement: El hook no bloquea escrituras legítimas

**Reason**: Acotaba el alcance del hook anti-append, que se retira junto con el requirement anterior.

**Migration**: Ninguna. Sin hook, ninguna escritura sobre el VFS se bloquea.
