# titulo-destacado-id-modal-detalle Specification

## Purpose

Mejora la prolijidad del título del modal de detalle de tarea destacando visualmente el ID de la
tarea mostrada.

## Requirements

### Requirement: ID de la tarea destacado en el título

El `.modal-title` de `#modal-detalle-tarea` (identificado por el `data-COD_PROCESO_SISTEMA_CONTROL`
del propio modal, no por un selector descendiente genérico, para no afectar los modales anidados
`modal-derivar`/`modal-agenda-tarea`) SHALL mostrar `#D-<COD_ASIGNACION_JK3>` en negrita (`<strong>`)
seguido del nombre de la tarea.

#### Scenario: Abrir el detalle de una tarea puntual
- **WHEN** se abre `#modal-detalle-tarea` para la tarea con `COD_ASIGNACION_JK3 = 6518`
- **THEN** el título del modal muestra `#D-6518` en negrita seguido de ` · ` y el nombre de la
  tarea
