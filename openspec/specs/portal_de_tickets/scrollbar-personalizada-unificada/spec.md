# scrollbar-personalizada-unificada Specification

## Purpose

Define el estilo visual de la scrollbar personalizada (ancho reducido, pista y thumb grises, estado
hover) a nivel de toda la plantilla "Portal de Tickets" (selector global `*::-webkit-scrollbar` con
`!important`), para que se vea igual en cualquier scrollbar de cualquier formulario montado sobre esa
plantilla sin repetir el CSS control por control.

## Requirements

### Requirement: Estilo unificado de scrollbar personalizada
En cualquier formulario que use la plantilla "Portal de Tickets", toda scrollbar vertical SHALL
mostrarse con ancho de 10px, pista de fondo `#f1f3f5` con `border-radius` 4px, y thumb de fondo
`#c7cdd6` con `border-radius` 4px y borde de 2px en el color de la pista, vía el selector global
`*::-webkit-scrollbar` (y derivados) con `!important` en cada propiedad en `plantilla.css`.

#### Scenario: Scroll en el historial del ticket de detalleTicketInterno
- **WHEN** el contenedor `#contenedor-mensajes` (hijo real con `overflow-y: auto` de
  `#ticket-card.scroll-personalizado`) del control HTMLBOX `CONTROL_FORM_1704234` (formulario
  `detalleTicketInterno`) tiene contenido que excede su alto
- **THEN** la scrollbar nativa de ese contenedor usa el ancho, pista y thumb definidos en
  `plantilla.css` de "Portal de Tickets", sin necesidad de un `<style>` propio en el control

#### Scenario: Hover sobre el thumb de la scrollbar
- **WHEN** el puntero pasa sobre el thumb de cualquier scrollbar de un formulario montado sobre la
  plantilla "Portal de Tickets"
- **THEN** el thumb cambia su color de fondo a `#a4acb8`

#### Scenario: Otro formulario de la plantilla no necesita CSS propio
- **WHEN** un formulario distinto de `detalleTicketInterno`, montado sobre la plantilla "Portal de
  Tickets", muestra cualquier scrollbar vertical y no define ningún `<style>` propio de scrollbar
- **THEN** esa scrollbar usa el mismo estilo personalizado (ancho, pista, thumb y hover) definido en
  `plantilla.css`, sin depender de la clase `.scroll-personalizado`

### Requirement: Alcance global, no scopeado a `.scroll-personalizado`
La regla de scrollbar personalizada definida en `plantilla.css` de "Portal de Tickets" SHALL
aplicarse mediante el selector global `*::-webkit-scrollbar` (y derivados `-track`/`-thumb`/
`-thumb:hover`) con `!important` en cada propiedad, afectando a toda scrollbar de la plantilla —
incluidas las que hoy no llevan la clase `.scroll-personalizado` (por ejemplo, la de `.contenido` o
la de `#resultados-search-procesos-abm.dropdown-menu`, que queda sobrescrita por las reglas globales
posteriores en el archivo).

#### Scenario: Scroll general de `.contenido` toma el estilo global
- **WHEN** el contenedor `.contenido` de cualquier formulario de la plantilla "Portal de Tickets"
  muestra su scrollbar vertical nativa
- **THEN** su apariencia queda definida por la regla global `*::-webkit-scrollbar` de
  `plantilla.css`, igual que cualquier otra scrollbar de la plantilla
