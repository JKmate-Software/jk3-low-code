# escritura-segura-vfs Specification

## Purpose

Evita que un agente pierda código al reescribir eventos del VFS de JK3 o cree eventos que el tipo de
control no admite, mediante reglas escritas en `CLAUDE.md`.

## Requirements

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
