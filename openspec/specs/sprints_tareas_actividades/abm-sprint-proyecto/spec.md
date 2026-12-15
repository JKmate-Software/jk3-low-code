# abm-sprint-proyecto Specification

## Purpose

Permite dar de alta, modificar y consultar un sprint de proyecto (`PROYECTOS_SPRINTS`) desde el
formulario web `abm/sprints_tareas_actividades`, que hoy no persiste ningún dato real por apuntar
a la tabla equivocada.

## Requirements

### Requirement: Alta de sprint de proyecto
El formulario `abm/sprints_tareas_actividades` SHALL permitir crear un registro en
`PROYECTOS_SPRINTS` con los campos `COD_PROYECTO`, `DESCRIPCION`, `FECHA_INICIO`, `FECHA_FIN`,
`ESTADO` y `OBSERVACIONES`, y opcionalmente `COD_AGENDA`.

#### Scenario: Alta exitosa con proyecto y descripción
- **WHEN** el usuario completa `COD_PROYECTO` y `DESCRIPCION` (campos requeridos) y guarda el
  registro
- **THEN** el evento `FORM_ONBEFOREINSERTRECORD` inserta un nuevo registro en `PROYECTOS_SPRINTS`,
  cuyo `COD_SPRINT` es asignado por el trigger `CRE_PROYECTOS_SPRINTS` vía
  `GEN_PROYECTOS_SPRINTS`

#### Scenario: Alta sin proyecto seleccionado
- **WHEN** el usuario intenta guardar sin completar `COD_PROYECTO`
- **THEN** el formulario rechaza el guardado antes de llamar a
  `FORM_ONBEFOREINSERTRECORD`, indicando que `COD_PROYECTO` es obligatorio

### Requirement: Modificación de sprint de proyecto existente
El formulario `abm/sprints_tareas_actividades` SHALL permitir modificar `DESCRIPCION`,
`FECHA_INICIO`, `FECHA_FIN`, `ESTADO`, `COD_AGENDA` y `OBSERVACIONES` de un sprint existente en
`PROYECTOS_SPRINTS`, identificado por su `COD_SPRINT`.

#### Scenario: Edición exitosa de un sprint
- **WHEN** el usuario abre un sprint existente, modifica `ESTADO` y guarda
- **THEN** el evento `FORM_ONBEFOREUPDATERECORD` actualiza el registro en `PROYECTOS_SPRINTS` con
  `COD_SPRINT` igual al del registro abierto, sin alterar su `COD_PROYECTO`

### Requirement: Carga inicial de un sprint existente
El evento `FORM_ONLOADRECORD` del formulario SHALL leer los valores vigentes del sprint desde
`PROYECTOS_SPRINTS` (no desde `SPRINTS_TAREAS_ACTIVIDADES`).

#### Scenario: Apertura de un sprint existente
- **WHEN** el usuario abre un registro existente de sprint
- **THEN** `FORM_ONLOADRECORD` carga los controles del formulario con los valores de la fila
  correspondiente de `PROYECTOS_SPRINTS`

### Requirement: Disponibilidad del sprint para el Administrador de Proyectos
Un sprint dado de alta por este formulario SHALL quedar disponible para el combo Sprint del
formulario 1002011598 (Administrador de Proyectos), que lo carga vía
`PROC_GET_SPRINT_PARA_PRJ`.

#### Scenario: Sprint recién creado visible en el combo
- **WHEN** se crea un sprint para un `COD_PROYECTO` desde `abm/sprints_tareas_actividades`
- **THEN** `PROC_GET_SPRINT_PARA_PRJ` incluye el sprint recién creado en su resultado
