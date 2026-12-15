# imagen-adjunta-kanban-card Specification

## Purpose

Permite identificar de un vistazo, sin abrir el detalle de la tarea, si una tarea del tablero kanban
de `abm/misTareas` tiene una imagen adjunta, mostrándola directamente en la kanban-card.

## Requirements

### Requirement: Los webservices del tablero devuelven el primer adjunto de la tarea
`GET_ACTUAL_HORARIOS_DES` y `GET_ASIGNACION_DESARROLLADORES` SHALL incluir en su salida los datos
del primer adjunto de la tarea (el de menor `COD_ARCHIVO_ASIGNACION_JK3`, mismo criterio de
"primero" que usa `GET_ARCHIVO_ASIGNACION`), incluyendo al menos nombre, extensión y ruta del
archivo, de forma que el front-end pueda determinar si es una imagen y construir su URL.

#### Scenario: Tarea con adjuntos
- **WHEN** se invoca `GET_ASIGNACION_DESARROLLADORES` o `GET_ACTUAL_HORARIOS_DES` para una tarea que
  tiene uno o más registros en `ARCHIVO_ASIGNACION_JK3`
- **THEN** la fila devuelta para esa tarea incluye nombre, extensión y ruta del adjunto con el menor
  `COD_ARCHIVO_ASIGNACION_JK3` de esa tarea

#### Scenario: Tarea sin adjuntos
- **WHEN** se invoca `GET_ASIGNACION_DESARROLLADORES` o `GET_ACTUAL_HORARIOS_DES` para una tarea que
  no tiene registros en `ARCHIVO_ASIGNACION_JK3`
- **THEN** los campos del primer adjunto devueltos para esa tarea son nulos

### Requirement: La kanban-card muestra la imagen del primer adjunto
La kanban-card de `abm/misTareas` SHALL mostrar, entre el ID de la tarea y el título, la imagen del
primer adjunto cuando ese adjunto sea de tipo imagen (según su extensión).

#### Scenario: Primer adjunto es imagen
- **WHEN** la tarea tiene un primer adjunto cuya extensión corresponde a un formato de imagen
- **THEN** la kanban-card renderiza esa imagen entre el ID y el título de la tarea
- **AND** el ancho de la imagen respeta el ancho fijo de la card y su alto queda acotado a un máximo
  fijo, recortando el excedente sin deformar la imagen ni agrandar la card

#### Scenario: No hay adjunto o el primer adjunto no es imagen
- **WHEN** la tarea no tiene adjuntos, o su primer adjunto no es de tipo imagen
- **THEN** la kanban-card se ve igual que antes de este cambio, sin huecos ni espacios vacíos entre
  el ID y el título

#### Scenario: El resto de la card mantiene su padding visual
- **WHEN** se renderiza cualquier kanban-card (con o sin imagen de adjunto)
- **THEN** el título, los badges y el resto de los elementos internos de la card mantienen un
  padding visualmente equivalente al que tenían antes de este cambio
