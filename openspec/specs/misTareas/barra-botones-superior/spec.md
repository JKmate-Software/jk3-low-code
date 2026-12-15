# barra-botones-superior Specification

## Purpose

Define el orden visual, el espaciado y los estilos (texto y clases CSS) de los botones de la barra
superior del formulario `abm/misTareas` (`BTN_FILTROS`, `BTN_ETIQUETAS`, `BTN_ARCHIVADOS`,
`BTN_REFRESCAR_TAREAS`, `BTN_AGREGAR_TAREA`), sin alterar el comportamiento funcional de ninguno.

## Requirements

### Requirement: Orden visual de los botones de la barra superior
El sistema SHALL presentar los botones de la barra superior de `abm/misTareas` en el siguiente
orden de izquierda a derecha: `BTN_FILTROS`, `BTN_ETIQUETAS`, `BTN_ARCHIVADOS`,
`BTN_REFRESCAR_TAREAS`, `BTN_AGREGAR_TAREA`.

#### Scenario: Carga del formulario
- **WHEN** el usuario abre el formulario `abm/misTareas`
- **THEN** los botones se muestran en el orden Filtros, Etiquetas, Archivados, Refrescar, Nueva
  Tarea

### Requirement: Espaciado entre Archivados y Refrescar
El sistema SHALL mostrar un espacio visible (gap o padding) entre `BTN_ARCHIVADOS` y
`BTN_REFRESCAR_TAREAS`, de forma que no aparezcan pegados entre sí. `BTN_FILTROS`, `BTN_ETIQUETAS`
y `BTN_ARCHIVADOS` SHALL mantener únicamente el espaciado por defecto entre sí (sin margen/gap
adicional).

#### Scenario: Visualización de la barra superior
- **WHEN** el usuario visualiza la barra superior del formulario
- **THEN** hay separación visible entre `BTN_ARCHIVADOS` y `BTN_REFRESCAR_TAREAS`
- **AND** `BTN_FILTROS`, `BTN_ETIQUETAS` y `BTN_ARCHIVADOS` no tienen espaciado adicional entre sí
  más allá del que aplica por defecto

### Requirement: Padding horizontal uniforme en los botones de la barra superior
`BTN_FILTROS`, `BTN_ETIQUETAS`, `BTN_ARCHIVADOS`, `BTN_REFRESCAR_TAREAS` y `BTN_AGREGAR_TAREA`
SHALL tener aplicada la clase de padding horizontal `px-1`.

#### Scenario: Padding de los botones
- **WHEN** el usuario visualiza la barra superior
- **THEN** los 5 botones (`BTN_FILTROS`, `BTN_ETIQUETAS`, `BTN_ARCHIVADOS`,
  `BTN_REFRESCAR_TAREAS`, `BTN_AGREGAR_TAREA`) tienen la clase `px-1`

### Requirement: Botón de refrescar solo con icono
`BTN_REFRESCAR_TAREAS` SHALL mostrarse sin el texto "Refrescar", conservando únicamente su icono, y
SHALL mantener su funcionalidad actual (disparar `BTN_REFRESCAR_TAREAS_CLICK`) sin cambios.

#### Scenario: Click en refrescar sin texto visible
- **WHEN** el usuario visualiza `BTN_REFRESCAR_TAREAS`
- **THEN** el botón no muestra el texto "Refrescar", solo el icono
- **WHEN** el usuario hace click en `BTN_REFRESCAR_TAREAS`
- **THEN** se ejecuta `BTN_REFRESCAR_TAREAS_CLICK` igual que antes del cambio

### Requirement: Texto del botón de alta de tarea
`BTN_AGREGAR_TAREA` SHALL mostrar el texto "Nueva Tarea" en lugar de "Agregar Tarea", conservando
su icono y su funcionalidad actual (disparar `CONTROL_FORM_170422483_CLICK`) sin cambios.

#### Scenario: Texto visible del botón de alta
- **WHEN** el usuario visualiza `BTN_AGREGAR_TAREA`
- **THEN** el botón muestra el texto "Nueva Tarea"

### Requirement: Clase btn-secondary en Filtros y su ausencia en Nueva Tarea
`BTN_FILTROS` SHALL tener aplicada la clase CSS `btn-secondary`. `BTN_AGREGAR_TAREA` SHALL NOT
tener aplicada la clase CSS `btn-secondary`.

#### Scenario: Clases CSS de los botones
- **WHEN** el usuario visualiza la barra superior
- **THEN** `BTN_FILTROS` tiene la clase `btn-secondary`
- **AND** `BTN_AGREGAR_TAREA` no tiene la clase `btn-secondary`
