# portal_de_tickets/componente-loading-reutilizable Specification

## Purpose

Componente de loading reutilizable (spinner + overlay) de la Plantilla JK3 "Portal de Tickets"
(`COD_PLANTILLA_JK3 = 170424`), disponible para los formularios que la comparten, acotado al
contenedor del componente visual que está cargando en cada momento (no un overlay de pantalla
completa).

## Requirements

### Requirement: Overlay de carga compartido, acotado por contenedor
`plantilla.js` de "Portal de Tickets" SHALL exponer funciones JS reutilizables
`mostrarSpinnerCarga(selectorContenedor)` / `ocultarSpinnerCarga(selectorContenedor)` que muestran
y ocultan un overlay dentro del contenedor indicado por `selectorContenedor`, basado en el markup
del `<div id="spinner">` ya presente en `plantilla.html` (fondo blanco, opacity ~70%, blur sobre el
contenido tapado, ícono `fa-spinner` en color primary del esquema Bootstrap del sistema). El
overlay SHALL cubrir únicamente el contenedor indicado, no la pantalla completa, y SHALL soportar
múltiples instancias visibles simultáneamente en contenedores distintos del mismo formulario.
Cuando el contenedor es una grilla (variante "caballo"), el overlay NO SHALL bloquear el scroll
(vertical, horizontal, ni el drag manual propio del wrapper de la grilla) mientras está visible.
Cuando el contenedor es una grilla, el overlay SHALL cubrir el bloque completo de la grilla (header
fijo + body con scroll + paginación, es decir el `.dataTables_wrapper` entero), no solo el área de
scroll del body, y el ícono "caballo" SHALL permanecer centrado respecto al viewport visible del
área de scroll tanto en reposo como mientras el usuario scrollea horizontalmente. El overlay (en
cualquiera de sus dos variantes, puntos o "caballo") NO SHALL quedar nunca por encima de un modal
(`.modal`) ni de su backdrop (`.modal-backdrop`) abierto sobre el mismo formulario.

#### Scenario: Mostrar el overlay de carga sobre un componente puntual
- **WHEN** el código de evento de un formulario que usa la Plantilla "Portal de Tickets" invoca
  `mostrarSpinnerCarga(selectorContenedor)` con el selector de un componente visual (ej. un panel
  de stat cards, un gráfico, un listado)
- **THEN** se muestra un overlay con fondo blanco, opacity ~70%, blur y el ícono `fa-spinner` en
  color primary, acotado al área de ese contenedor (no a la pantalla completa), dejando el resto
  del formulario interactuable

#### Scenario: Ocultar el overlay de carga de un componente puntual
- **WHEN** el código de evento de un formulario invoca `ocultarSpinnerCarga(selectorContenedor)`
  con el mismo selector usado para mostrarlo
- **THEN** el overlay de ese contenedor desaparece, sin afectar overlays visibles en otros
  contenedores del mismo formulario

#### Scenario: Overlays simultáneos en componentes distintos del mismo formulario
- **WHEN** un formulario invoca `mostrarSpinnerCarga()` sobre dos o más contenedores distintos
  antes de que terminen de resolver sus respectivas llamadas (ej. el panel de stat cards y el
  gráfico de prioridades cargando al mismo tiempo)
- **THEN** cada contenedor muestra su propio overlay de forma independiente, y ocultar el overlay
  de uno de ellos (al resolver su llamada) no oculta el overlay de los demás que siguen cargando

#### Scenario: Scroll de una grilla habilitado mientras su overlay "caballo" está visible
- **WHEN** `mostrarSpinnerCarga(selectorContenedor)` muestra el overlay "caballo" sobre una grilla
  y el usuario intenta scrollear esa grilla (rueda, touch, o drag manual del wrapper) antes de que
  la llamada resuelva
- **THEN** la grilla scrollea con normalidad (vertical y horizontal), con el overlay y el caballo
  permaneciendo siempre visualmente por encima del contenido mientras se scrollea

#### Scenario: Overlay "caballo" cubre el bloque completo de la grilla
- **WHEN** `mostrarSpinnerCarga(selectorContenedor)` muestra el overlay "caballo" sobre una grilla
  (ej. `misTicketsInterno`, `dashboardTicketsInterno`)
- **THEN** el overlay cubre visualmente todo el bloque de la grilla, incluyendo el header fijo y el
  body con scroll, no solo el área interna de `.dataTables_scroll`

#### Scenario: Overlay "caballo" permanece centrado al scrollear horizontalmente
- **WHEN** el overlay "caballo" está visible sobre una grilla con scroll horizontal y el usuario
  scrollea la grilla hacia la izquierda o la derecha
- **THEN** el ícono "caballo" permanece centrado respecto al viewport visible del área de scroll,
  sin desplazarse hacia un costado ni salir del área visible

#### Scenario: El overlay nunca queda por encima de un modal abierto
- **WHEN** hay un modal (`.modal`) abierto sobre el formulario y, mientras tanto, se invoca
  `mostrarSpinnerCarga(selectorContenedor)` sobre un contenedor que queda detrás de ese modal
  (variante puntos o "caballo")
- **THEN** el overlay se dibuja por debajo del modal y de su `.modal-backdrop`, nunca por encima
