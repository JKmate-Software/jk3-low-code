## ADDED Requirements

### Requirement: Scroll contenido y buscador en el listado de etiquetas

El modal "Etiquetas" (`#modal-etiquetas`) SHALL contener el scroll vertical del listado de etiquetas
dentro de `#CONTENEDOR_ETIQUETAS` (`max-height: 50vh`, `overflow-y: auto`), con `.modal-body` en
`overflow: hidden`, de forma que el modal no crezca indefinidamente al haber muchas etiquetas. El
modal SHALL incluir, debajo de la línea separadora existente y arriba de `#CONTENEDOR_ETIQUETAS`, un
input de búsqueda con el mismo estilo que los demás buscadores del sistema (ícono de lupa de fondo)
que filtre por JS, en el cliente, las etiquetas visibles dentro de `#CONTENEDOR_ETIQUETAS` a medida
que el usuario tipea, sin invocar ningún webservice adicional.

#### Scenario: Scroll contenido con muchas etiquetas

- **WHEN** el usuario abre `#modal-etiquetas` y tiene más etiquetas de las que entran en `50vh`
- **THEN** el scroll aparece dentro de `#CONTENEDOR_ETIQUETAS` y el modal `#modal-etiquetas` no crece
  más allá de su tamaño definido

#### Scenario: Filtrado en tiempo real por nombre

- **WHEN** el usuario tipea un texto en el nuevo input de búsqueda del modal "Etiquetas"
- **THEN** las etiquetas de `#CONTENEDOR_ETIQUETAS` cuyo nombre no coincide con el texto tipeado se
  ocultan en tiempo real, sin recargar el modal ni invocar ningún webservice
