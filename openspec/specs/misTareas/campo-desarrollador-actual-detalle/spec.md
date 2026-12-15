# campo-desarrollador-actual-detalle Specification

## Purpose

Garantiza que el detalle de tarea de `abm/misTareas` muestre explícitamente el desarrollador
actualmente asignado (`COD_DESARROLLADOR_ACTUAL`), tanto en el panel de solo lectura como en el
texto visible del select "Desarrollador *" del modal de editar/crear, evitando que ese dato se
confunda con el de quien modificó la tarea por última vez.

## Requirements

### Requirement: Panel de detalle muestra el desarrollador actual

El panel de detalle de tarea (`verDetalleTarea`, HTML de `CONTROL_FORM_17042392`) SHALL incluir un
campo "Desarrollador", ubicado entre "Desarrollador modifica" y "Responsable", que muestra
`DESARROLLADOR_ACTUAL`.

#### Scenario: Tarea con desarrollador actual asignado
- **WHEN** el usuario abre el detalle de una tarea cuyo `COD_DESARROLLADOR_ACTUAL` tiene un
  desarrollador asignado
- **THEN** el panel muestra un campo "Desarrollador" (nuevo, entre "Desarrollador modifica" y
  "Responsable") con el nombre `DESARROLLADOR_ACTUAL` de esa tarea

#### Scenario: Orden de campos del panel no se altera para el resto
- **WHEN** el usuario abre el detalle de cualquier tarea
- **THEN** "Desarrollador creador" (`DESARROLLADOR_CREA`) y "Desarrollador modifica"
  (`DESARROLLADOR_MOD`) siguen mostrando los mismos valores que antes, sin verse afectados por el
  campo nuevo

### Requirement: Texto visible del select "Desarrollador *" coincide con el desarrollador actual

El select "Desarrollador *" (`#selDesAEA`) del modal de editar/crear tarea SHALL mostrar como texto
visible (`#selDesAEA_JKSEARCH`) el mismo `DESARROLLADOR_ACTUAL` que persiste el valor del select
(`COD_DESARROLLADOR`/`COD_DESARROLLADOR_ACTUAL`), en vez de `DESARROLLADOR_MOD`.

#### Scenario: Abrir editar tarea con desarrollador actual distinto del que modificó por última vez
- **WHEN** el usuario abre para editar una tarea cuyo `DESARROLLADOR_ACTUAL` es distinto de
  `DESARROLLADOR_MOD`
- **THEN** el texto visible del select "Desarrollador *" muestra `DESARROLLADOR_ACTUAL`, no
  `DESARROLLADOR_MOD`

#### Scenario: El valor persistido no cambia
- **WHEN** el usuario guarda una tarea sin modificar el select "Desarrollador *"
- **THEN** el valor enviado para `COD_DESARROLLADOR` sigue siendo el mismo que antes del cambio (el
  desarrollador actual de la tarea) -- este requirement solo corrige el texto visible, no el valor
  persistido
