## Purpose

Componente de loading reutilizable (spinner + overlay) de la Plantilla JK3 "Portal de Tickets"
(`COD_PLANTILLA_JK3 = 170424`), disponible para los formularios que la comparten, acotado al
contenedor del componente visual que está cargando en cada momento (no un overlay de pantalla
completa).

## ADDED Requirements

### Requirement: Overlay de carga compartido, acotado por contenedor
`plantilla.js` de "Portal de Tickets" SHALL exponer funciones JS reutilizables
`mostrarSpinnerCarga(selectorContenedor)` / `ocultarSpinnerCarga(selectorContenedor)` que muestran
y ocultan un overlay dentro del contenedor indicado por `selectorContenedor`, basado en el markup
del `<div id="spinner">` ya presente en `plantilla.html` (fondo blanco, opacity ~70%, blur sobre el
contenido tapado, ícono `fa-spinner` en color primary del esquema Bootstrap del sistema). El
overlay SHALL cubrir únicamente el contenedor indicado, no la pantalla completa, y SHALL soportar
múltiples instancias visibles simultáneamente en contenedores distintos del mismo formulario.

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
