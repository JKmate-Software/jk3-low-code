## MODIFIED Requirements

### Requirement: Selector múltiple de etiquetas en el panel de filtros

El panel de filtros `COLLAPSE_FILTROS` SHALL incluir un control de selección múltiple para elegir
una o más etiquetas, poblado con el mismo origen de datos que usa el webservice de
`PROC_LIST_ETIQUETAS_TAREAS` (recreado desde `PROC_LIST_ETIQUETAS_PERSONALES` para sacar "PERSONAL"
del nombre ahora que el catálogo es global; catálogo GLOBAL de etiquetas, ya no filtrado por
`COD_USUARIO` de sesión), cargado al abrir el panel de filtros (`BTN_FILTROS`) en vez de al tocar la
lupa de `INPUT_ETIQUETAS_FILTRO`, de forma que la grilla del submodal de selección
(`#modal-select-etiquetas-filtro`) ya quede precargada antes de que el usuario toque la lupa,
evitando el parpadeo de recargarla en ese momento (mismo criterio que el picker de etiqueta del
modal de tarea).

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

#### Scenario: Apertura del panel de filtros precarga la grilla del picker
- **WHEN** el usuario abre el panel de filtros tocando `BTN_FILTROS`
- **THEN** el sistema carga la grilla de selección de etiquetas de `#modal-select-etiquetas-filtro`
  con el catálogo global de etiquetas, antes de que el usuario toque la lupa de
  `INPUT_ETIQUETAS_FILTRO`

#### Scenario: Apertura del picker de etiqueta del filtro no recarga la grilla
- **WHEN** el usuario toca la lupa de `INPUT_ETIQUETAS_FILTRO`, ya con el panel de filtros abierto
- **THEN** el sistema abre `#modal-select-etiquetas-filtro` mostrando la grilla ya precargada, sin
  volver a solicitar los datos
