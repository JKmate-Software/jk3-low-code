## Purpose

Mejora la prolijidad del título del modal de detalle de tarea destacando visualmente el ID de la
tarea mostrada.

## ADDED Requirements

### Requirement: ID de la tarea destacado en el título

El `.modal-title` de `#modal-detalle-tarea` (hoy texto fijo "Detalle de tarea") SHALL incluir el
`COD_ASIGNACION_JK3` de la tarea mostrada, con un tratamiento visual destacado (por ejemplo
negrita), sin perder el texto descriptivo del modal.

#### Scenario: Abrir el detalle de una tarea puntual
- **WHEN** se abre `#modal-detalle-tarea` para la tarea con `COD_ASIGNACION_JK3 = 6518`
- **THEN** el título del modal muestra el ID `6518` con un estilo visualmente destacado (ej.
  negrita) junto al texto "Detalle de tarea"
