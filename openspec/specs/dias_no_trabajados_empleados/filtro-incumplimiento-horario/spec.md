# filtro-incumplimiento-horario Specification

## Purpose

Define qué registros debe listar la grilla de control de trabajo del formulario
`abm/dias_no_trabajados_empleados` cuando el usuario activa el checkbox "Solo días no
trabajados", para que muestre incumplimientos reales de horario y no ausencias totales únicamente
ni excesos de horario.

## Requirements

### Requirement: Filtro de incumplimiento de horario en la grilla de control de trabajo
Cuando el checkbox `solo_dia_no_trabajados` está tildado, el webservice
`DiasNoTrabajadosEmpleados` (`COD_METODO_WEBSERVICE` 1125058) invocado desde
`cargarGrillaHorarios()` SHALL devolver únicamente los registros de
`PROC_GET_CONTROL_TRABAJO` donde `MINUTOS_TRABAJADOS < MINUTOS_A_TRABAJAR`, dentro del
rango de fechas seleccionado.

#### Scenario: Empleado con ausencia total
- **WHEN** el checkbox `solo_dia_no_trabajados` está tildado y un empleado tiene
  `MINUTOS_TRABAJADOS = 0` y `MINUTOS_A_TRABAJAR > 0` en el rango de fechas listado
- **THEN** la grilla `GRILLA_CONTROL_TRABAJO` incluye ese registro

#### Scenario: Empleado con incumplimiento parcial
- **WHEN** el checkbox `solo_dia_no_trabajados` está tildado y un empleado tiene
  `0 < MINUTOS_TRABAJADOS < MINUTOS_A_TRABAJAR` en el rango de fechas listado (por
  ejemplo, se retiró antes de completar su jornada)
- **THEN** la grilla `GRILLA_CONTROL_TRABAJO` incluye ese registro

#### Scenario: Empleado que cumplió o superó su horario
- **WHEN** el checkbox `solo_dia_no_trabajados` está tildado y un empleado tiene
  `MINUTOS_TRABAJADOS >= MINUTOS_A_TRABAJAR` en el rango de fechas listado
- **THEN** la grilla `GRILLA_CONTROL_TRABAJO` NO incluye ese registro

### Requirement: Listado completo sin filtro cuando el checkbox está destildado
Cuando el checkbox `solo_dia_no_trabajados` está destildado, el webservice
`ControlTrabajoEmpleados` (`COD_METODO_WEBSERVICE` 1125059) invocado desde
`cargarGrillaHorarios()` SHALL seguir devolviendo todos los registros de
`PROC_GET_CONTROL_TRABAJO` en el rango de fechas seleccionado, sin aplicar el filtro de
incumplimiento de horario.

#### Scenario: Checkbox destildado no se ve afectado por el nuevo filtro
- **WHEN** el checkbox `solo_dia_no_trabajados` está destildado y se lista un rango de
  fechas
- **THEN** la grilla `GRILLA_CONTROL_TRABAJO` incluye todos los registros del rango,
  incluidos los de empleados que cumplieron o superaron su horario
