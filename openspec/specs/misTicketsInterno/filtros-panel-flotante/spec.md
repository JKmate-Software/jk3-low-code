# misTicketsInterno/filtros-panel-flotante Specification

## Purpose

Definir cómo se presenta e interactúa el panel de filtros del formulario "Mis Tickets Interno": como
un panel flotante anclado al borde derecho de `BTN_FILTROS`, en vez de un collapse inline que empuja
el listado, siguiendo el mismo patrón ya resuelto para "Mis Tareas" pero con anclaje a la derecha.

## Requirements

### Requirement: Apertura del panel de filtros como panel flotante anclado a la derecha
Al hacer click en `BTN_FILTROS`, el sistema SHALL mostrar el panel de filtros (`PANEL COLLAPSE`,
`#CONTROL_FORM_17042357`) como un panel flotante posicionado debajo de `BTN_FILTROS` y anclado a su
borde derecho, superpuesto sobre el contenido del formulario. El listado y el resto de los controles
del formulario SHALL permanecer en su posición original, sin ser desplazados por la apertura del
panel.

#### Scenario: Abrir filtros no desplaza el listado
- **WHEN** el usuario hace click en `BTN_FILTROS` estando el panel de filtros cerrado
- **THEN** el panel de filtros se muestra como panel flotante debajo de `BTN_FILTROS`, anclado a su
  borde derecho, superpuesto sobre el listado, y la posición del listado no cambia

#### Scenario: El panel no se sale del viewport por la derecha
- **WHEN** el usuario hace click en `BTN_FILTROS`, ubicado al fondo a la derecha de la pantalla
- **THEN** el panel de filtros se posiciona de modo que su borde derecho coincide con el borde derecho
  de `BTN_FILTROS` y el panel crece hacia la izquierda si es necesario, sin quedar cortado ni
  desbordar el viewport por la derecha

### Requirement: Cierre del panel de filtros
El sistema SHALL cerrar el panel de filtros cuando el usuario: (a) vuelve a hacer click en
`BTN_FILTROS` estando el panel abierto, o (b) hace click en cualquier punto fuera del panel mientras
está abierto.

#### Scenario: Click en Filtros vuelve a cerrar el panel
- **WHEN** el usuario hace click en `BTN_FILTROS` estando el panel de filtros abierto
- **THEN** el panel de filtros se oculta

#### Scenario: Click afuera cierra el panel
- **WHEN** el panel de filtros está abierto y el usuario hace click en cualquier elemento fuera del
  panel y fuera de `BTN_FILTROS`
- **THEN** el panel de filtros se oculta

### Requirement: Botón Limpiar dentro del panel flotante
El sistema SHALL ubicar `BTN_LIMPIAR` dentro del panel flotante de filtros, agrupado junto con el
resto de los controles de filtro (`SELECT_RESPONSABLE`, `SELECT_PRIORIDAD`, `SELECT_CLIENTE`,
`select_agendado_a`, `INPUT_NRO_TICKET`, filtros de fecha), en lugar de fuera del panel.

#### Scenario: Limpiar visible junto a los demás filtros
- **WHEN** el usuario abre el panel de filtros
- **THEN** `BTN_LIMPIAR` se muestra dentro del panel flotante, junto con los demás controles de
  filtro

### Requirement: Comportamiento responsive del panel flotante
El sistema SHALL posicionar y mostrar correctamente el panel de filtros tanto en resoluciones de
escritorio como en resoluciones angostas (mobile/tablet), sin que el panel quede cortado fuera del
viewport ni superpuesto de forma ilegible sobre `BTN_FILTROS`.

#### Scenario: Apertura en pantalla angosta
- **WHEN** el usuario hace click en `BTN_FILTROS` en una resolución angosta (mobile/tablet)
- **THEN** el panel de filtros se muestra completamente visible dentro del viewport, anclado al borde
  derecho de `BTN_FILTROS`, sin desplazar el listado
