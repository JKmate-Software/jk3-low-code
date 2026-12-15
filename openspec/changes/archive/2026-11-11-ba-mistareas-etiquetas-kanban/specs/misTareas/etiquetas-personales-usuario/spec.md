## ADDED Requirements

### Requirement: Panel contenedor en el selector de etiqueta
El modal `#modal-select-etiqueta` SHALL envolver la grilla `grillaSelEtiqueta` en un control
contenedor con clase `panel-sin-header` (mismo patrón que los paneles sin encabezado ya usados en
otras secciones de `abm/misTareas`, ej. `CONTROL_FORM_17042425`/`CONTROL_FORM_17042421`), sin
agregar ningún título ni encabezado visible a ese panel.

#### Scenario: Grilla contenida en el panel sin header
- **WHEN** el usuario abre `#modal-select-etiqueta` (click en el buscador de `#txtEtiquetaAEA`)
- **THEN** `grillaSelEtiqueta` queda renderizada dentro de un elemento con clase `panel-sin-header`
  y no se muestra ningún título de panel

### Requirement: Badge de color en la columna "nombre" del selector de etiqueta
La columna `NOMBRE` de `grillaSelEtiqueta` SHALL renderizar el nombre de cada etiqueta dentro de un
`<span class="badge badge-<color>">`, usando el color propio de esa fila (campo `COLOR`), en vez de
texto plano. Si la fila no tiene color asignado, SHALL mostrarse como `badge` sin clase `badge-<color>`
adicional (mismo criterio que `renderizarEtiquetasPersonales` usa hoy para el listado del modal
"Etiquetas").

#### Scenario: Etiqueta con color
- **WHEN** `grillaSelEtiqueta` lista una fila cuyo campo `COLOR` es `azul`
- **THEN** la columna `NOMBRE` de esa fila muestra el nombre envuelto en `<span class="badge badge-azul">`

#### Scenario: Etiqueta sin color
- **WHEN** `grillaSelEtiqueta` lista una fila cuyo campo `COLOR` es nulo/vacío
- **THEN** la columna `NOMBRE` de esa fila muestra el nombre envuelto en `<span class="badge">`, sin
  clase `badge-<color>` adicional

### Requirement: Ubicación de la etiqueta en la kanban-card
La `kanban-card` SHALL dejar de mostrar la etiqueta de la tarea (`ETIQUETA_NOMBRE`) en la fila de
cabecera (junto a `#D-<COD_ASIGNACION_JK3>`, `#T-<NRO_TICKET>` y la razón social) y SHALL mostrarla,
cuando `ETIQUETA_NOMBRE` esté presente, en la misma columna donde se muestra la fecha de compromiso,
inmediatamente debajo de esta (fecha arriba, etiqueta debajo, ambas en filas separadas dentro de esa
columna). Cuando la tarea no tenga etiqueta, esa columna SHALL mostrar únicamente la fecha de
compromiso (o nada, si tampoco corresponde mostrar fecha), sin dejar un espacio en blanco reservado.

#### Scenario: Tarea con etiqueta y fecha de compromiso
- **WHEN** se renderiza la `kanban-card` de una tarea con `ETIQUETA_NOMBRE` y `FECHA_COMPROMISO` no
  nulos
- **THEN** la fila de cabecera de la card ya no incluye la etiqueta, y la columna de la fecha de
  compromiso muestra la fecha arriba y la etiqueta debajo

#### Scenario: Tarea sin etiqueta
- **WHEN** se renderiza la `kanban-card` de una tarea con `ETIQUETA_NOMBRE` nulo/vacío
- **THEN** la columna de la fecha de compromiso no muestra ninguna fila de etiqueta

### Requirement: Estilo de la etiqueta en la kanban-card
La etiqueta mostrada en la `kanban-card` (ver requirement "Ubicación de la etiqueta en la
kanban-card") SHALL dejar de usar la clase `badge-<color>`/`badge-etiqueta-kanban` y SHALL usar en su
lugar la clase `text-<color>` correspondiente al color de la etiqueta (`ETIQUETA_COLOR`), con el
ícono `<div class="icon-tag"></div>` ubicado a la izquierda del texto, ambos (ícono y texto) pintados
con ese mismo color.

#### Scenario: Etiqueta con color en la kanban-card
- **WHEN** se renderiza la etiqueta de una tarea con `ETIQUETA_COLOR` igual a `verde`
- **THEN** el texto de la etiqueta en la `kanban-card` usa la clase `text-verde` (no `badge-verde`) y
  antes del texto aparece `<div class="icon-tag"></div>` con ese mismo color

### Requirement: Etiqueta correcta en el modal de detalle de tarea
El modal de detalle de tarea SHALL mostrar, en `#etiqueta-ticket`, la etiqueta real de la tarea
actualmente abierta (`ETIQUETA_NOMBRE`/`ETIQUETA_COLOR` de esa tarea puntual), y SHALL actualizar ese
valor cada vez que se abre el detalle de una tarea distinta — no debe persistir la etiqueta de una
tarea previamente vista.

#### Scenario: Abrir detalle de dos tareas distintas con etiquetas distintas
- **WHEN** el usuario abre el detalle de la tarea A (con una etiqueta) y luego, sin recargar el
  formulario, abre el detalle de la tarea B (con una etiqueta diferente)
- **THEN** `#etiqueta-ticket` muestra la etiqueta de la tarea A al abrir su detalle, y la etiqueta de
  la tarea B al abrir el detalle de esta — nunca la misma etiqueta para ambas si sus etiquetas
  difieren

#### Scenario: Tarea sin etiqueta
- **WHEN** el usuario abre el detalle de una tarea sin `ETIQUETA_NOMBRE`
- **THEN** la fila `#fila-etiqueta-ticket` queda oculta

### Requirement: Precarga de etiqueta en el modal de edición abierto desde el detalle
Cuando el modal de edición de tarea (`#modal-editar-desc`, función `abrirModalEdicion`) se abre desde
el modal de detalle de una tarea que tiene una etiqueta asignada (`COD_ETIQUETAS_PERSONALES` no
nulo), el select `#txtEtiquetaAEA` SHALL venir precargado con el nombre de esa etiqueta ya asignada,
sin requerir que el usuario la vuelva a seleccionar.

#### Scenario: Edición de una tarea con etiqueta ya asignada
- **WHEN** el usuario abre el detalle de una tarea que tiene `COD_ETIQUETAS_PERSONALES` asignado y
  luego abre su modal de edición
- **THEN** `#txtEtiquetaAEA` aparece precargado con el nombre de la etiqueta ya asignada a esa tarea

#### Scenario: Edición de una tarea sin etiqueta asignada
- **WHEN** el usuario abre el detalle de una tarea sin `COD_ETIQUETAS_PERSONALES` y luego abre su
  modal de edición
- **THEN** `#txtEtiquetaAEA` aparece vacío
