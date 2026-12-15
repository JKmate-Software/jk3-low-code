# zindex-modal-agregar-sobre-detalle Specification

## Purpose

Garantiza que, en el formulario `abm/misTareas`, el modal `#modal-agregar-tarea` quede siempre
visible por encima de `#modal-detalle-tarea` cuando ambos están presentes en el DOM.

## Requirements

### Requirement: Orden de apilado entre modal de agregar tarea y modal de detalle
Cuando `#modal-agregar-tarea` y `#modal-detalle-tarea` están ambos presentes/activos en el DOM del
formulario `abm/misTareas`, el sistema SHALL mostrar `#modal-agregar-tarea` completo y por encima de
`#modal-detalle-tarea`.

#### Scenario: Se abre el modal de agregar tarea con el modal de detalle activo
- **WHEN** `#modal-detalle-tarea` está presente/activo y el usuario abre `#modal-agregar-tarea`
- **THEN** `#modal-agregar-tarea` se muestra completo, por encima de `#modal-detalle-tarea` y de su
  backdrop

#### Scenario: El modal de detalle se usa solo, sin el modal de agregar tarea abierto
- **WHEN** solo `#modal-detalle-tarea` está presente/activo (sin `#modal-agregar-tarea` abierto)
- **THEN** `#modal-detalle-tarea` mantiene su comportamiento y apariencia actuales, sin cambios
