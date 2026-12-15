# sidebar-sin-scroll-resoluciones-chicas Specification

## Purpose

Define el comportamiento responsivo del alto del sidebar del Portal de Tickets (`#sidebar-nav`)
para que su contenido entre completo sin scroll vertical en resoluciones de pantalla chicas.

## Requirements

### Requirement: Sidebar sin scroll vertical en resoluciones chicas
En resoluciones de pantalla donde el alto de viewport es menor al necesario para mostrar todos
los ítems de `#sidebar-nav` con su espaciado estándar, el sidebar SHALL compactar espaciados y/o
alturas de sus ítems (en vez de permitir overflow con scroll vertical) de modo que todo el
contenido entre completo sin necesidad de hacer scroll.

#### Scenario: Resolución chica sin scroll
- **WHEN** el usuario abre el Portal de Tickets en una resolución de pantalla chica (ej. notebook
  de baja resolución o ventana achicada) donde hoy aparece scroll vertical en `#sidebar-nav`
- **THEN** todos los ítems del sidebar son visibles sin necesidad de hacer scroll vertical dentro
  de `#sidebar-nav`

#### Scenario: Resolución mediana/grande no se ve afectada
- **WHEN** el usuario abre el Portal de Tickets en una resolución mediana o grande donde
  `#sidebar-nav` ya entraba sin scroll
- **THEN** el layout del sidebar se mantiene sin cambios visibles respecto del comportamiento
  previo (mismos espaciados estándar, sin scroll)

### Requirement: Legibilidad y accesibilidad de los ítems preservada
Al compactar espaciados/alturas para evitar el scroll vertical, cada ítem de `#sidebar-nav` SHALL
seguir siendo legible y clickeable (sin recortarse, superponerse ni ocultarse), tanto en modo
expandido como en modo reducido.

#### Scenario: Ítems legibles tras compactar
- **WHEN** el sidebar compacta sus espaciados por estar en una resolución de pantalla chica
- **THEN** cada ítem del menú (texto en modo expandido, ícono en modo reducido) sigue siendo
  legible y clickeable, sin recortes ni superposición entre ítems

### Requirement: Compatibilidad con el comportamiento existente del sidebar
El ajuste de alto responsivo SHALL preservar el comportamiento ya cubierto por `sidebar-ux`
(tooltips en modo reducido, ancho expandido calculado dinámicamente, transición animada al
colapsar/expandir) y por `sidebar-admin-clientes-usuarios`, `sidebar-dashboards-admin` y
`sidebar-mi-agenda`.

#### Scenario: El resto del comportamiento del sidebar sigue igual
- **WHEN** el usuario interactúa con el sidebar (hover para tooltip, expandir/colapsar, navegar a
  un ítem) en una resolución de pantalla chica
- **THEN** el comportamiento es el mismo que en una resolución donde no aplica la compactación por
  alto, salvo por el espaciado/altura reducidos de los ítems
