# salto-linea-textarea Specification

## Purpose

Define el comportamiento esperado al presionar Enter dentro de un control `TEXTAREA` nativo de JK3,
usando `descripcionAEA` del modal de alta/edición de tarea de `misTareas` como caso reproducible.

## Requirements

### Requirement: Enter inserta salto de línea en TEXTAREA
Al presionar la tecla Enter con el foco dentro del control `descripcionAEA` (o cualquier otro control
de tipo `TEXTAREA`, `COD_TIPO_CONTROL=5`), el sistema SHALL insertar un salto de línea en la posición
del cursor, sin disparar ninguna otra acción (como el submit del formulario ABM).

#### Scenario: Enter dentro de descripcionAEA agrega una línea nueva
- **WHEN** el usuario tiene el foco en `descripcionAEA` (modal de alta/edición de tarea de
  `misTareas`) y presiona Enter
- **THEN** se inserta un salto de línea en el texto del control en la posición del cursor y el
  formulario ABM no se envía ni se cierra el modal

#### Scenario: Enter no dispara otra acción del formulario
- **WHEN** el usuario presiona Enter dentro de `descripcionAEA`
- **THEN** no se ejecuta ningún evento de guardado/submit del formulario asociado a esa tecla

### Requirement: El salto de línea se persiste al guardar
El texto guardado de un `TEXTAREA` SHALL conservar los saltos de línea tal cual fueron escritos por
el usuario, sin perderlos ni convertirlos en espacios, tanto en el valor enviado al webservice de
guardado como en el valor recargado al reabrir el registro.

#### Scenario: Guardar una tarea con descripción multilínea
- **WHEN** el usuario escribe en `descripcionAEA` un texto con dos o más líneas separadas por Enter y
  guarda la tarea (botón `BUTTON_ENVIAR`)
- **THEN** el valor persistido conserva los saltos de línea originales

#### Scenario: Reabrir una tarea con descripción multilínea
- **WHEN** se reabre para edición una tarea cuya descripción tiene saltos de línea persistidos
- **THEN** `descripcionAEA` muestra el texto con esos mismos saltos de línea, sin colapsarlos en una
  sola línea
