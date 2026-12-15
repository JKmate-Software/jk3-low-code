# limite-tareas-en-curso-por-desarrollador Specification

## Purpose

Garantiza que el límite configurable de tareas en curso simultáneas (`cantidadTareasEnCursoPermitidas`)
se respete por desarrollador dueño, incluso cuando la columna `EN_CURSO` del tablero de
`170421183-misTareas` muestra la vista combinada de varios desarrolladores.

## Requirements

### Requirement: El límite de tareas en curso se evalúa por desarrollador dueño
Cuando la columna `EN_CURSO` muestra tareas de más de un desarrollador (vista "todos" del filtro de
admin), el sistema SHALL evaluar `cantidadTareasEnCursoPermitidas` contando únicamente las tareas en
curso cuyo `COD_DESARROLLADOR` coincide con el desarrollador dueño de la tarea que se intenta
iniciar o reemplazar -- nunca contra el total combinado de tareas en curso de todos los
desarrolladores visibles en esa columna.

#### Scenario: La vista combinada no bloquea con tareas repartidas entre varios desarrolladores
- **WHEN** la vista "todos" del admin muestra 6 tareas en curso repartidas entre 2 desarrolladores
  (3 cada uno) y se arrastra una tarea nueva hacia `EN_CURSO` para uno de esos 2 desarrolladores
- **THEN** el sistema no bloquea el movimiento ni exige reemplazo, porque ese desarrollador todavía
  tiene menos de `cantidadTareasEnCursoPermitidas` tareas propias en curso

#### Scenario: Un desarrollador en su límite sigue bloqueado en la vista combinada
- **WHEN** un desarrollador ya tiene exactamente `cantidadTareasEnCursoPermitidas` tareas en curso
  propias, visibles dentro de la vista "todos" del admin, y se intenta iniciar una tarea más para ese
  mismo desarrollador
- **THEN** el sistema exige reemplazo (o bloquea el inicio directo) igual que en la vista de un solo
  desarrollador

#### Scenario: El límite sigue aplicando igual en la vista de un solo desarrollador
- **WHEN** un desarrollador (viendo su propio tablero, o un admin con ese desarrollador seleccionado
  en el filtro) tiene `cantidadTareasEnCursoPermitidas` tareas en curso
- **THEN** el sistema exige reemplazo antes de permitir iniciar una tarea adicional, igual que antes
  de este cambio
