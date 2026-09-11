# espaciado-tarjetas-categorias Specification

## Purpose

Asegura que las cards de tipo/categoría/subcategoría de reclamo que se renderizan en el asistente de
selección de `abm/ingreso_reclamo` tengan separación visual lateral y superior consistente entre sí,
sin alterar cuántas entran por fila.

## Requirements

### Requirement: Espaciado entre tarjetas del asistente de categorías
El sistema DEBE renderizar espaciado lateral y superior entre las cards de tipo/categoría/subcategoría
de reclamo pintadas dentro del contenedor `#asistente` (control `100201423`), sin reducir la cantidad
de cards que entran por fila respecto del layout actual (`col-md-4` × 3 = 12 columnas).

#### Scenario: Selección de tipo de reclamo muestra tarjetas espaciadas
- **WHEN** el formulario `abm/ingreso_reclamo` ejecuta `crearListadoTiposReclamos` y pinta las cards
  de tipo de reclamo dentro de `#asistente`
- **THEN** cada card tiene separación lateral y superior visible respecto de las cards vecinas y del
  contenido previo, y siguen entrando 3 cards por fila en pantallas anchas

#### Scenario: Selección de categoría mantiene 3 tarjetas por fila
- **WHEN** `crearListadoCategoriasReclamos` pinta las cards de categoría dentro de `#asistente`
- **THEN** el espaciado agregado no reduce la cantidad de cards por fila respecto del comportamiento
  actual (3 por fila con `col-md-4`)

#### Scenario: Listado de subcategorías respeta el mismo espaciado
- **WHEN** `crearListadoSubCategoriasReclamos` pinta las cards de subcategoría dentro de `#asistente`
- **THEN** las cards muestran el mismo espaciado lateral y superior que los otros dos niveles
  (tipos y categorías)

#### Scenario: Las cards de los costados no quedan pegadas al borde de la sección
- **WHEN** se pintan cards en `#asistente` y alguna queda en el borde izquierdo o derecho de la fila
  (primera o última columna)
- **THEN** esa card muestra separación real respecto del borde exterior de la sección `#listado_reclamos`,
  no solo respecto de sus cards vecinas
