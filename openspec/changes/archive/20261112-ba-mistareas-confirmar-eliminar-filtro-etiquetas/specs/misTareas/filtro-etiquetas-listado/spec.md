## Purpose

Permite acotar el listado/kanban de tareas de `abm/misTareas` por una o más etiquetas personales del
usuario, desde el panel de filtros ya existente (`COLLAPSE_FILTROS`).

## ADDED Requirements

### Requirement: Selector múltiple de etiquetas en el panel de filtros
El panel de filtros `COLLAPSE_FILTROS` SHALL incluir un control de selección múltiple para elegir una
o más etiquetas personales del usuario autenticado, poblado con el mismo origen de datos que usa el
webservice de `PROC_LIST_ETIQUETAS_PERSONALES` (etiquetas propias del `COD_USUARIO` de sesión).

#### Scenario: Control visible junto a los demás filtros
- **WHEN** el usuario abre el panel de filtros
- **THEN** ve un control de selección múltiple de etiquetas, junto a los filtros ya existentes
  (prioridad, desarrollador responsable, desarrollador, estado, tipo, empresa, fecha desde, fecha
  hasta, código de tarea)

#### Scenario: Opciones limitadas a las etiquetas propias
- **WHEN** el usuario abre el selector de etiquetas del panel de filtros
- **THEN** las opciones mostradas son únicamente las etiquetas creadas por el usuario autenticado

### Requirement: Aplicación del filtro por etiquetas al listado de tareas
Al aplicar los filtros (click en `BTN_BUSCAR_FILTROS`) con una o más etiquetas seleccionadas en el
panel de filtros, el sistema SHALL mostrar en el listado/kanban únicamente las tareas cuya
`COD_ETIQUETAS_PERSONALES` corresponda a alguna de las etiquetas seleccionadas, combinando ese filtro
con el resto de los filtros activos (criterio AND entre campos distintos, OR entre las etiquetas
seleccionadas entre sí).

#### Scenario: Filtrar por una etiqueta
- **WHEN** el usuario selecciona una etiqueta en el panel de filtros y aplica los filtros
- **THEN** el listado muestra únicamente las tareas que tienen asignada esa etiqueta

#### Scenario: Filtrar por varias etiquetas
- **WHEN** el usuario selecciona más de una etiqueta en el panel de filtros y aplica los filtros
- **THEN** el listado muestra las tareas que tienen asignada cualquiera de las etiquetas
  seleccionadas

#### Scenario: Combinación con otros filtros activos
- **WHEN** el usuario selecciona una etiqueta y además un filtro de estado, y aplica los filtros
- **THEN** el listado muestra únicamente las tareas que cumplen ambos criterios a la vez

#### Scenario: Sin etiquetas seleccionadas
- **WHEN** el usuario aplica los filtros sin seleccionar ninguna etiqueta
- **THEN** el listado no se acota por etiqueta, igual que el comportamiento previo a este cambio
