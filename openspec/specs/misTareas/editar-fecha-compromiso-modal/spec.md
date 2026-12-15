# editar-fecha-compromiso-modal Specification

## Purpose

Permite cargar y editar la fecha de compromiso de una tarea directamente desde el modal de
agregar/editar, sin depender de otro proceso, persistiéndola vía los webservices ya existentes.

## Requirements

### Requirement: Input de fecha de compromiso en el modal de agregar/editar

El modal de agregar/editar tarea SHALL mostrar un input `type="date"` opcional para
`FECHA_COMPROMISO`, precargado con `tarea.FECHA_COMPROMISO` al editar una tarea existente (vacío si
es nula o al agregar una tarea nueva), y SHALL enviar su valor -- vacío incluido -- en
`SET_ASIGNACION_JK3` (alta) / `UDP_ASIGNACION_JK3` (edición) al guardar.

#### Scenario: Editar tarea con fecha de compromiso cargada

- **WHEN** el usuario abre el modal de editar de una tarea que tiene `FECHA_COMPROMISO` cargada
- **THEN** el input de fecha del modal muestra esa fecha

#### Scenario: Editar tarea sin fecha de compromiso cargada

- **WHEN** el usuario abre el modal de editar de una tarea cuya `FECHA_COMPROMISO` es nula
- **THEN** el input de fecha del modal aparece vacío

#### Scenario: Agregar tarea nueva

- **WHEN** el usuario abre el modal para agregar una tarea nueva
- **THEN** el input de fecha aparece vacío por defecto

#### Scenario: Guardar cambio de fecha al editar

- **WHEN** el usuario modifica el input de fecha en el modal de editar y guarda los cambios
- **THEN** `UDP_ASIGNACION_JK3` recibe el nuevo valor de `FECHA_COMPROMISO`

#### Scenario: Guardar fecha al crear una tarea

- **WHEN** el usuario carga el input de fecha en el modal de agregar y guarda la tarea nueva
- **THEN** `SET_ASIGNACION_JK3` recibe ese valor de `FECHA_COMPROMISO`

#### Scenario: Guardar sin cargar fecha (campo opcional)

- **WHEN** el usuario deja el input de fecha vacío (al crear o editar) y guarda
- **THEN** se envía `FECHA_COMPROMISO` nulo/vacío sin bloquear el guardado de la tarea
