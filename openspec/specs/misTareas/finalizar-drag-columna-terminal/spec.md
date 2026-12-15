# finalizar-drag-columna-terminal Specification

## Purpose

Hace que `modal-detener` se comporte como un modal de cierre ("Finalizar") en vez de pausa
("Detener") cuando el arrastre en el tablero de `170421183-misTareas` mueve una tarea incompleta a
una columna terminal, reflejando que ese destino implica 100% de avance.

## Requirements

### Requirement: Modal de finalizar al arrastrar a columna terminal con avance incompleto
Cuando el desarrollador arrastra una tarea con `AVANCE` <100% hacia la columna "Finalizada" o
"Finaliza desarrollo", sin distinción de la columna de origen (incluido `EN_CURSO`), el sistema SHALL
abrir `modal-detener` en modo "Finalizar": el botón de confirmación (`CONTROL_FORM_17042411`) SHALL
mostrar el texto "Finalizar" en vez de "Detener", y la nota/label del modal SHALL decir "Finalizar
tarea" en vez de "Iniciar tarea"/"Detener tarea".

#### Scenario: Arrastre desde EN_CURSO con avance incompleto
- **WHEN** el desarrollador arrastra una tarea con `AVANCE` <100% desde `EN_CURSO` hacia "Finalizada"
  o "Finaliza desarrollo"
- **THEN** se abre `modal-detener` con el botón `CONTROL_FORM_17042411` mostrando "Finalizar" y la
  nota del modal mostrando "Finalizar tarea"

#### Scenario: Arrastre desde una columna distinta de EN_CURSO con avance incompleto
- **WHEN** el desarrollador arrastra una tarea con `AVANCE` <100% desde cualquier columna que no sea
  `EN_CURSO` hacia "Finalizada" o "Finaliza desarrollo"
- **THEN** se abre `modal-detener` con el botón `CONTROL_FORM_17042411` mostrando "Finalizar" y la
  nota del modal mostrando "Finalizar tarea"

### Requirement: Selector de porcentaje forzado a 100 y bloqueado
Cuando `modal-detener` se abre en modo "Finalizar" (según el requisito anterior), el selector de
porcentaje de avance SHALL mostrar el valor 100, SHALL permanecer visible, y SHALL quedar
deshabilitado para edición mientras el modal esté en ese modo.

#### Scenario: Selector de porcentaje al abrir en modo Finalizar
- **WHEN** `modal-detener` se abre en modo "Finalizar" por un arrastre a columna terminal con avance
  <100%
- **THEN** el selector de porcentaje de avance muestra 100, está visible y no acepta edición del
  usuario

### Requirement: Sin cambio de comportamiento con avance ya completo
Cuando la tarea arrastrada hacia "Finalizada" o "Finaliza desarrollo" ya tiene `AVANCE` = 100, el
sistema SHALL mantener el comportamiento actual de `modal-detener` (modo "Detener", sin forzar modo
"Finalizar").

#### Scenario: Arrastre con avance ya al 100%
- **WHEN** el desarrollador arrastra una tarea con `AVANCE` = 100 hacia "Finalizada" o "Finaliza
  desarrollo"
- **THEN** `modal-detener` conserva su comportamiento actual, sin forzar el modo "Finalizar" descripto
  en los requisitos anteriores
