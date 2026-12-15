## ADDED Requirements

### Requirement: Elevación visual del panel flotante de filtros
El sistema SHALL aplicar al panel `COLLAPSE_FILTROS`, cuando se muestra como panel flotante, una
sombra de elevación (`box-shadow: 0 .5rem 1.5rem rgba(0, 0, 0, .25)` o un ajuste visualmente
equivalente) que lo distinga del contenido subyacente. La sombra SHALL dibujarse completa, sin ser
recortada por el contenedor padre, y su aplicación no SHALL alterar el posicionamiento anclado a
`BTN_FILTROS`, el ancho fijo del panel (350-450px) ni el comportamiento de apertura/cierre existentes.

#### Scenario: Sombra visible al abrir el panel de filtros
- **WHEN** el usuario hace click en `BTN_FILTROS` y `COLLAPSE_FILTROS` se muestra como panel flotante
- **THEN** el panel se ve rodeado por una sombra de elevación (`box-shadow` equivalente a
  `0 .5rem 1.5rem rgba(0, 0, 0, .25)`)

#### Scenario: Sombra no recortada cerca del borde de la pantalla
- **WHEN** `COLLAPSE_FILTROS` se abre con `BTN_FILTROS` ubicado cerca del borde del viewport
- **THEN** la sombra del panel se dibuja completa, sin cortes por `overflow` del contenedor padre ni
  scroll indeseado, y el posicionamiento, ancho y contenido del panel permanecen sin cambios
