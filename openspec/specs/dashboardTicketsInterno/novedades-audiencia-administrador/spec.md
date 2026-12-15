# novedades-audiencia-administrador Specification

## Purpose

Agrega al dashboard interno de tickets un carrusel de novedades/artículos publicados dirigidos a la
audiencia administrador, replicando el mecanismo que ya existe en `dashboardTicketsCliente` para la
audiencia cliente.

## Requirements

### Requirement: El dashboard interno muestra novedades con audiencia administrador
El formulario `170421174-dashboardTicketsInterno` SHALL invocar el webservice
`HD_GET_TODOS_ARTICULOS` con el parámetro `I_AUDIENCIA` en `1` durante su evento `onLoad`, y SHALL
pintar el resultado en un carrusel de novedades análogo al de `dashboardTicketsCliente`
(`carrouselNovedades`), mostrando artículos cuya `AUDIENCIA` sea `1` (administrador) o `2` (ambas
audiencias).

#### Scenario: Hay artículos publicados para audiencia administrador
- **WHEN** `HD_GET_TODOS_ARTICULOS(1)` devuelve al menos un artículo publicado con `AUDIENCIA IN
  (1, 2)`
- **THEN** el dashboard interno muestra un carrusel con esos artículos (título, categoría y enlace
  "Conocé más" hacia `/abm/helpDesk?view=articulo&slug=<SLUG>`), limitado a los primeros 5

#### Scenario: No hay artículos publicados para audiencia administrador
- **WHEN** `HD_GET_TODOS_ARTICULOS(1)` no devuelve ningún artículo
- **THEN** el dashboard interno no muestra la sección de novedades (mismo comportamiento que
  `dashboardTicketsCliente` cuando `resultados.length === 0`)

### Requirement: La sección de novedades del dashboard interno es de solo lectura
Esta capability SHALL limitarse a mostrar artículos ya publicados; la creación, edición o
publicación de artículos de `ARTICULOS_HELPDESK`/`ARTICULOS_HELPDESK_VERSIONES` queda fuera de
alcance (no existe hoy ningún ABM de este tipo entre los formularios montados en esta instancia).

#### Scenario: El dashboard interno no ofrece administrar artículos
- **WHEN** un administrador ve la sección "Novedades" del dashboard interno
- **THEN** no se le ofrece ningún control para crear, editar o despublicar artículos desde esa
  sección
