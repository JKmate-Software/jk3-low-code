## MODIFIED Requirements

### Requirement: Selector múltiple de etiquetas en el panel de filtros

El panel de filtros `COLLAPSE_FILTROS` SHALL incluir un control de selección múltiple para elegir
una o más etiquetas, poblado con el mismo origen de datos que usa el webservice de
`PROC_LIST_ETIQUETAS_TAREAS` (recreado desde `PROC_LIST_ETIQUETAS_PERSONALES` para sacar "PERSONAL"
del nombre ahora que el catálogo es global; catálogo GLOBAL de etiquetas, ya no filtrado por
`COD_USUARIO` de sesión).

#### Scenario: Control visible junto a los demás filtros
- **WHEN** el usuario abre el panel de filtros
- **THEN** ve un control de selección múltiple de etiquetas, junto a los filtros ya existentes
  (prioridad, desarrollador responsable, desarrollador, estado, tipo, empresa, fecha desde, fecha
  hasta, código de tarea)

#### Scenario: Opciones limitadas a las etiquetas propias
- **WHEN** el usuario abre el selector de etiquetas del panel de filtros
- **THEN** ya NO está limitado a las etiquetas propias: las opciones mostradas son todas las del
  catálogo global, sin importar qué usuario las haya creado

#### Scenario: Opciones incluyen el catálogo completo
- **WHEN** el usuario abre el selector de etiquetas del panel de filtros
- **THEN** las opciones mostradas incluyen todas las etiquetas del catálogo, sin importar qué
  usuario las haya creado

### Requirement: Aplicación del filtro por etiquetas al listado de tareas

Al aplicar los filtros (click en `BTN_BUSCAR_FILTROS`) con una o más etiquetas seleccionadas en el
panel de filtros, el sistema SHALL mostrar en el listado/kanban únicamente las tareas que tengan
asociada, en la tabla puente tarea-etiqueta, AL MENOS UNA de las etiquetas seleccionadas,
combinando ese filtro con el resto de los filtros activos (criterio AND entre campos distintos, OR
entre las etiquetas seleccionadas entre sí).

#### Scenario: Filtrar por una etiqueta
- **WHEN** el usuario selecciona una etiqueta en el panel de filtros y aplica los filtros
- **THEN** el listado muestra únicamente las tareas que tienen asociada esa etiqueta (sola o junto a
  otras)

#### Scenario: Filtrar por varias etiquetas
- **WHEN** el usuario selecciona más de una etiqueta en el panel de filtros y aplica los filtros
- **THEN** el listado muestra las tareas que tienen asociada cualquiera de las etiquetas
  seleccionadas, aunque cada tarea tenga además otras etiquetas no seleccionadas

#### Scenario: Combinación con otros filtros activos
- **WHEN** el usuario selecciona una etiqueta y además un filtro de estado, y aplica los filtros
- **THEN** el listado muestra únicamente las tareas que cumplen ambos criterios a la vez

#### Scenario: Sin etiquetas seleccionadas
- **WHEN** el usuario aplica los filtros sin seleccionar ninguna etiqueta
- **THEN** el listado no se acota por etiqueta, igual que el comportamiento previo a este cambio
