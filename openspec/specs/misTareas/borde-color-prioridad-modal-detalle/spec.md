# borde-color-prioridad-modal-detalle Specification

## Purpose

Agrega al modal de detalle de tarea un indicador visual de prioridad mediante un borde de color,
reutilizando la paleta de colores por prioridad ya existente en el sistema.

## Requirements

### Requirement: Borde de color según prioridad

El `.modal-content` de `#modal-detalle-tarea` (identificado por su propio
`data-COD_PROCESO_SISTEMA_CONTROL`, no por un selector descendiente genérico — ver nota de alcance
más abajo) SHALL mostrar un borde izquierdo de color correspondiente a la `PRIORIDAD` de la tarea
mostrada (el mismo valor que alimenta el badge `#prioridad-ticket`), usando la misma paleta de
colores por prioridad ya utilizada en otras partes del sistema (sin definir colores nuevos).

#### Scenario: Abrir el detalle de una tarea con prioridad asignada
- **WHEN** se abre `#modal-detalle-tarea` para una tarea con una `PRIORIDAD` determinada
- **THEN** el `.modal-content` muestra un borde izquierdo del color asociado a esa prioridad en la
  paleta existente del sistema

#### Scenario: Tarea sin prioridad asignada
- **WHEN** se abre `#modal-detalle-tarea` para una tarea con `PRIORIDAD` nula
- **THEN** el `.modal-content` no muestra ningún borde de color de prioridad (o usa el color neutro
  que ya define la paleta existente para "sin prioridad", si existe)

### Requirement: El borde no se filtra a modales anidados

`modal-derivar` y `modal-agenda-tarea` viven anidados dentro del mismo contenedor DOM que
`#modal-detalle-tarea` (mismo `COD_PROCESO_SIST_CONTROL_PADRE` en la estructura del formulario). El
borde de color por prioridad SHALL aplicarse únicamente al `.modal-content` propio de
`#modal-detalle-tarea`, nunca al de esos modales anidados.

#### Scenario: Abrir el modal de "derivar a otro desarrollador" o de agenda
- **WHEN** desde el detalle de una tarea se abre `modal-derivar` o `modal-agenda-tarea`
- **THEN** ninguno de esos modales muestra el borde de color por prioridad ni el título en negrita
  del modal de detalle
