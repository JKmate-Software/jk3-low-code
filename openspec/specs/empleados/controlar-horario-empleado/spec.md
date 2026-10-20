# controlar-horario-empleado Specification

## Purpose

Permite marcar, por empleado, si se le debe controlar el horario (marcaciones, incumplimientos,
horas extras) o si queda exceptuado de ese control.

## Requirements

### Requirement: Campo CONTROLAR_HORARIO en EMPLEADOS
La tabla `EMPLEADOS` SHALL tener una columna `CONTROLAR_HORARIO` (SMALLINT, NOT NULL, DEFAULT 1)
que indique si al empleado se le debe controlar el horario. Todo empleado ya existente antes de
este cambio SHALL conservar el valor 1 (controla horario), de modo que no cambie su comportamiento
actual.

#### Scenario: Empleado existente conserva el control de horario
- **WHEN** se agrega la columna `CONTROLAR_HORARIO` a una tabla `EMPLEADOS` con filas ya cargadas
- **THEN** cada fila existente queda con `CONTROLAR_HORARIO = 1`

#### Scenario: Empleado nuevo sin indicar el campo
- **WHEN** se crea un empleado nuevo sin enviar explicitamente `CONTROLAR_HORARIO`
- **THEN** la fila se inserta con `CONTROLAR_HORARIO = 1`

### Requirement: Check "Controlar Horario" en el formulario de Empleados
El formulario `100924739-empleados` SHALL exponer un control checkbox titulado "Controlar Horario",
bindeado al campo `CONTROLAR_HORARIO`, ubicado en el mismo panel que los checks "Operador
Funeraria" (`ES_OPERADOR_FUN`) y "Es Cremador" (`ES_CREMADOR`). El usuario SHALL poder tildarlo o
destildarlo libremente al editar un empleado.

#### Scenario: Usuario destilda "Controlar Horario" para un empleado
- **WHEN** un usuario abre un empleado en el formulario de Empleados y destilda el check "Controlar
  Horario"
- **THEN** al guardar, `CONTROLAR_HORARIO` queda en 0 para ese empleado

#### Scenario: Usuario deja "Controlar Horario" tildado
- **WHEN** un usuario abre un empleado en el formulario de Empleados y no toca el check "Controlar
  Horario" (queda tildado)
- **THEN** al guardar, `CONTROLAR_HORARIO` queda en 1 para ese empleado
