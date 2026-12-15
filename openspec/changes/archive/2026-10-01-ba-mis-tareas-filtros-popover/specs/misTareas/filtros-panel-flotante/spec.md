## Purpose

Definir cómo se presenta e interactúa el panel de filtros del formulario "Mis Tareas": como un panel
flotante (popover) anclado al botón que lo dispara, en vez de un bloque que se expande empujando el
resto del layout.

## ADDED Requirements

### Requirement: Apertura del panel de filtros como popover flotante
Al hacer click en `BTN_FILTROS`, el sistema SHALL mostrar `COLLAPSE_FILTROS` como un panel flotante
posicionado y anclado a `BTN_FILTROS`, superpuesto sobre el contenido del formulario. El tablero
kanban y el resto de los controles del formulario SHALL permanecer en su posición original, sin ser
desplazados por la apertura del panel.

#### Scenario: Abrir filtros no desplaza el tablero kanban
- **WHEN** el usuario hace click en `BTN_FILTROS` estando `COLLAPSE_FILTROS` cerrado
- **THEN** `COLLAPSE_FILTROS` se muestra como panel flotante anclado a `BTN_FILTROS`, superpuesto
  sobre el tablero kanban, y la posición del tablero kanban no cambia

### Requirement: Cierre del panel de filtros
El sistema SHALL cerrar el panel `COLLAPSE_FILTROS` cuando el usuario: (a) vuelve a hacer click en
`BTN_FILTROS` estando el panel abierto, (b) hace click en cualquier punto fuera del panel mientras
está abierto, o (c) presiona `BTN_BUSCAR_FILTROS` estando el panel abierto.

#### Scenario: Click en Filtros vuelve a cerrar el panel
- **WHEN** el usuario hace click en `BTN_FILTROS` estando `COLLAPSE_FILTROS` abierto
- **THEN** `COLLAPSE_FILTROS` se oculta

#### Scenario: Click afuera cierra el panel
- **WHEN** el panel `COLLAPSE_FILTROS` está abierto y el usuario hace click en cualquier elemento
  fuera del panel y fuera de `BTN_FILTROS`
- **THEN** `COLLAPSE_FILTROS` se oculta

#### Scenario: Buscar cierra el panel
- **WHEN** el panel `COLLAPSE_FILTROS` está abierto y el usuario presiona `BTN_BUSCAR_FILTROS`
- **THEN** el tablero se recarga con los filtros aplicados (`BTN_BUSCAR_FILTROS_CLICK` sin cambios de
  lógica) y `COLLAPSE_FILTROS` se oculta

### Requirement: Ancho y legibilidad del panel flotante
El sistema SHALL limitar el ancho del panel `COLLAPSE_FILTROS` a un valor fijo entre 350px y 450px
cuando se muestra como popover, preservando la visibilidad de todos los campos de filtro existentes
(prioridad, desarrollador responsable, desarrollador, estado, tipo, empresa, fecha desde, fecha
hasta, código de tarea). Si el contenido del panel excede la altura disponible, el sistema SHALL
mostrar scroll interno dentro del panel en lugar de recortar contenido.

#### Scenario: Panel angosto con scroll interno
- **WHEN** el panel `COLLAPSE_FILTROS` está abierto y su contenido excede la altura visible disponible
- **THEN** el panel mantiene su ancho fijo (350-450px) y muestra una barra de scroll interna,
  permaneciendo todos los campos accesibles mediante scroll

### Requirement: Comportamiento responsive del panel flotante
El sistema SHALL posicionar y mostrar correctamente el panel `COLLAPSE_FILTROS` como popover tanto en
resoluciones de escritorio como en resoluciones angostas (mobile/tablet), sin que el panel quede
cortado fuera del viewport ni superpuesto de forma ilegible sobre `BTN_FILTROS`.

#### Scenario: Apertura en pantalla angosta
- **WHEN** el usuario hace click en `BTN_FILTROS` en una resolución angosta (mobile/tablet)
- **THEN** `COLLAPSE_FILTROS` se muestra como panel flotante completamente visible dentro del
  viewport, sin desplazar el tablero kanban
