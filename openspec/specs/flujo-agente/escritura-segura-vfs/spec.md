# escritura-segura-vfs Specification

## Purpose

Evita que un agente pierda código al escribir archivos del VFS de JK3 (que no respeta el modo append)
y que cree eventos que el tipo de control no admite, combinando una barrera automática en el harness
con reglas escritas en `CLAUDE.md`.

## Requirements

### Requirement: El harness bloquea el append por shell sobre el VFS

Un comando de las tools `Bash` o `PowerShell` que escribe en modo append (`>>` con o sin descriptor,
`Add-Content`, `Out-File -Append`, `tee -a`/`tee --append`) SHALL ser bloqueado antes de ejecutarse
cuando su destino está dentro del VFS: una ruta que contiene el segmento `JK3-ADA` (con `/` o `\`, sin
distinguir mayúsculas), una ruta en la unidad virtual `Z:`, o una ruta relativa resuelta desde un
directorio de trabajo que está dentro del VFS. El bloqueo SHALL devolver al agente un mensaje que
explique que el VFS reemplaza el archivo entero con el buffer escrito y que la forma correcta es
escribir el archivo completo con Edit/Write y releerlo.

#### Scenario: echo con >> sobre un evento

- **WHEN** el agente ejecuta con `Bash` `echo "// x" >> JK3-ADA/Forms/100385023-reasignar_articulos/eventos/100385023-FORM_SCRIPTS.js`
- **THEN** el comando no se ejecuta, `100385023-FORM_SCRIPTS.js` no cambia y el agente recibe el mensaje con el motivo y la forma correcta

#### Scenario: Add-Content sobre la unidad virtual

- **WHEN** el agente ejecuta con `PowerShell` `Add-Content -Path Z:\DESARROLLO\Forms\100385023-reasignar_articulos\eventos\100385023-FORM_SCRIPTS.js -Value "// x"`
- **THEN** el comando no se ejecuta y el agente recibe el mismo mensaje

#### Scenario: Ruta relativa desde dentro del VFS

- **WHEN** el directorio de trabajo es `JK3-ADA/Forms/100385023-reasignar_articulos` y el agente ejecuta `cat nuevo.js >> eventos/100385023-FORM_SCRIPTS.js`
- **THEN** el comando es bloqueado

### Requirement: El hook no bloquea escrituras legítimas

El bloqueo SHALL limitarse a appends con destino en el VFS. SHALL NOT bloquear la escritura completa
(`>`, `Set-Content`, `Out-File` sin `-Append`), los appends con destino fuera del VFS (scratchpad,
`db-scripts/`, `docs/`, `/dev/null`) ni comandos que solo leen archivos del VFS. Si el hook no puede
interpretar la entrada, SHALL dejar pasar el comando (fail-open) en vez de bloquear el shell entero.

#### Scenario: Append fuera del VFS

- **WHEN** el agente ejecuta `echo "x" >> docs/explorations/notas.md` o `comando 2>> /dev/null`
- **THEN** el comando se ejecuta normalmente

#### Scenario: Escritura completa sobre el VFS

- **WHEN** el agente ejecuta `cat /tmp/completo.js > JK3-ADA/Forms/100385023-reasignar_articulos/eventos/100385023-FORM_SCRIPTS.js`
- **THEN** el hook no lo bloquea

#### Scenario: Lectura del VFS

- **WHEN** el agente ejecuta `grep -n cargarGrid JK3-ADA/Forms/100385023-reasignar_articulos/eventos/100385023-FORM_SCRIPTS.js`
- **THEN** el comando se ejecuta normalmente

### Requirement: CLAUDE.md documenta la escritura segura de eventos

`CLAUDE.md` SHALL incluir, entre las reglas constantes de la capa de implementación: (a) la prohibición
del append por shell sobre el VFS con su motivo y el incidente de `100385023-reasignar_articulos`;
(b) que un evento existente se modifica escribiendo el archivo completo con Edit/Write y releyéndolo en
frío contra el original, porque la compilación no detecta código perdido; (c) que el VFS recorta el
salto de línea final, así que una diferencia de 1 byte que avisa Write es normal; (d) que antes de
`crear_evento_control`/`crear_evento_columna_grilla` hay que confirmar que el tipo de evento figura en
`relaciones_controles` de `skills/esquema-eventos.json` para ese tipo de control (en SELECTDATASET,
`COD_TIPO_CONTROL` 17, se usa `onSelectItem`, no `change`), porque la tool no lo valida y no existe
tool para borrar un evento.

#### Scenario: Agente nuevo agrega una función a FORM_SCRIPTS.js

- **WHEN** a un agente en una sesión nueva se le pide "agregá una función a FORM_SCRIPTS.js" de un formulario montado
- **THEN** reescribe el código completo (Edit/Write sobre el `.js`, o `crear_evento_*` con el código entero, que versiona el evento sin duplicarlo), lo relee y no usa append

#### Scenario: Evento sobre un SELECTDATASET

- **WHEN** a un agente se le pide reaccionar al cambio de selección del combo `ejercicio` (100202290, `COD_TIPO_CONTROL` 17) de `1002011628-ingreso_asientos`
- **THEN** crea el evento `onSelectItem`, no `change`
