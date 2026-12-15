## Purpose

Agrega al modal de detalle de tarea un indicador visual de prioridad mediante un borde de color,
reutilizando la paleta de colores por prioridad ya existente en el sistema.

## ADDED Requirements

### Requirement: Borde de color según prioridad

El `.modal-content` de `#modal-detalle-tarea` SHALL mostrar un borde de color correspondiente a la
`PRIORIDAD` de la tarea mostrada (el mismo valor que alimenta el badge `#prioridad-ticket`),
usando la misma paleta de colores por prioridad ya utilizada en otras partes del sistema (sin
definir colores nuevos).

#### Scenario: Abrir el detalle de una tarea con prioridad asignada
- **WHEN** se abre `#modal-detalle-tarea` para una tarea con una `PRIORIDAD` determinada
- **THEN** el `.modal-content` muestra un borde del color asociado a esa prioridad en la paleta
  existente del sistema

#### Scenario: Tarea sin prioridad asignada
- **WHEN** se abre `#modal-detalle-tarea` para una tarea con `PRIORIDAD` nula
- **THEN** el `.modal-content` no muestra ningún borde de color de prioridad (o usa el color neutro
  que ya define la paleta existente para "sin prioridad", si existe)
