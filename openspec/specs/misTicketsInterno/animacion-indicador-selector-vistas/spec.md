# animacion-indicador-selector-vistas Specification

## Purpose

Define el comportamiento visual del indicador de tab activo dentro del selector de vistas
(`.selector-mostrar-grupo` / `.selector-mostrar-btn`) de `misTicketsInterno`, de forma que el cambio
de tab se perciba como un desplazamiento continuo en vez de un salto abrupto.

## Requirements

### Requirement: Animación de deslizamiento del indicador activo
Al seleccionar un tab distinto dentro de `.selector-mostrar-grupo` en `misTicketsInterno`, el
indicador visual del tab activo (caja blanca con `box-shadow` que hoy agrega la clase
`.selector-mostrar-btn.active`) SHALL desplazarse con una animación de deslizamiento desde la
posición del tab previamente activo hasta la posición del tab recién seleccionado, en lugar de
aparecer de golpe.

#### Scenario: Cambio de tab activo dentro del mismo selector
- **WHEN** el usuario hace click en un `.selector-mostrar-btn` distinto al que está actualmente
  marcado con la clase `active` dentro de `.selector-mostrar-grupo`
- **THEN** el indicador de tab activo se desplaza visualmente desde la posición del botón
  anteriormente activo hasta la posición del botón recién clickeado, en vez de aparecer directamente
  sobre el nuevo botón

### Requirement: Aspecto visual existente sin cambios
El ajuste de animación SHALL preservar el fondo gris del contenedor `.selector-mostrar-grupo`, la
tipografía y los colores de texto ya definidos, sin alterar el aspecto general del componente fuera
de la transición de posición del indicador activo.

#### Scenario: Estilo del contenedor tras el cambio
- **WHEN** se aplica la animación de deslizamiento al indicador activo
- **THEN** el contenedor `.selector-mostrar-grupo` mantiene el mismo fondo gris, padding y colores de
  texto que tenía antes del cambio
