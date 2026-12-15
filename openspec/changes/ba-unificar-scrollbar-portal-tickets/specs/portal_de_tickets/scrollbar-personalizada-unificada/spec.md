## Purpose

Define el estilo visual de la scrollbar personalizada (ancho reducido, pista y thumb grises, estado
hover) para cualquier contenedor marcado con la clase `.scroll-personalizado` dentro de un formulario
montado sobre la plantilla "Portal de Tickets", para que se vea igual en cualquier formulario sin
repetir el CSS control por control.

## ADDED Requirements

### Requirement: Estilo unificado de scrollbar personalizada
En cualquier formulario que use la plantilla "Portal de Tickets", un elemento con la clase
`.scroll-personalizado` SHALL mostrar la scrollbar vertical con ancho de 10px, pista de fondo
`#f1f3f5` con `border-radius` 4px, y thumb de fondo `#c7cdd6` con `border-radius` 4px y borde de 2px
en el color de la pista.

#### Scenario: Scroll en el historial del ticket de detalleTicketInterno
- **WHEN** el contenedor `#ticket-card.scroll-personalizado` del control HTMLBOX `CONTROL_FORM_1704234`
  (formulario `detalleTicketInterno`) tiene contenido que excede su alto
- **THEN** la scrollbar nativa de ese contenedor usa el ancho, pista y thumb definidos en
  `plantilla.css` de "Portal de Tickets", sin necesidad de un `<style>` propio en el control

#### Scenario: Hover sobre el thumb de la scrollbar
- **WHEN** el puntero pasa sobre el thumb de una scrollbar dentro de `.scroll-personalizado`
- **THEN** el thumb cambia su color de fondo a `#a4acb8`

#### Scenario: Otro formulario de la plantilla reutiliza la clase sin CSS propio
- **WHEN** un formulario distinto de `detalleTicketInterno`, montado sobre la plantilla "Portal de
  Tickets", marca un contenedor scrolleable con la clase `.scroll-personalizado` y no define ningún
  `<style>` propio de scrollbar
- **THEN** ese contenedor muestra la misma scrollbar personalizada (ancho, pista, thumb y hover)
  definida en `plantilla.css`

### Requirement: Alcance acotado a `.scroll-personalizado`
La regla de scrollbar personalizada definida en `plantilla.css` de "Portal de Tickets" SHALL aplicarse
únicamente a elementos con la clase `.scroll-personalizado` (vía selector scopeado, no un
`::-webkit-scrollbar` global) y no SHALL alterar la apariencia de otras scrollbars nativas de la
plantilla (por ejemplo, la de `.contenido` o la de `#resultados-search-procesos-abm.dropdown-menu`).

#### Scenario: Scroll general de `.contenido` no cambia
- **WHEN** el contenedor `.contenido` de cualquier formulario de la plantilla "Portal de Tickets"
  muestra su scrollbar vertical nativa y no tiene la clase `.scroll-personalizado`
- **THEN** su apariencia no se ve afectada por la nueva regla de scrollbar personalizada
