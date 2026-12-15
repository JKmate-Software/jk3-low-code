# scroll-contenido-bajo-topbar Specification

## Purpose

Define que el scroll vertical nativo del navegador, en los formularios que usan la plantilla
compartida "Portal de Tickets", se aplique exclusivamente al contenedor de contenido debajo de la
topbar fija (`.top-bar`), de modo que esta última quede siempre completa y nunca sea atravesada
visualmente por la barra de scroll.

## Requirements

### Requirement: Scroll acotado al contenedor de contenido

En cualquier formulario que use la plantilla "Portal de Tickets", cuando el contenido renderizado
dentro de `.contenido` exceda el alto disponible debajo de `.top-bar`, el scroll vertical nativo del
navegador SHALL aplicarse únicamente a `.contenido`, sin que `html`/`body` generen su propio scroll
vertical de documento.

#### Scenario: Formulario con contenido suficiente para generar scroll
- **WHEN** se renderiza un formulario de la plantilla "Portal de Tickets" cuyo `.contenido` supera el
  alto disponible debajo de `.top-bar`
- **THEN** aparece una única scrollbar vertical nativa acotada a `.contenido`, y `html`/`body` no
  generan scroll vertical propio

### Requirement: Topbar siempre completa y sin scrollbar superpuesta

La `.top-bar` SHALL permanecer visualmente completa (sin que la scrollbar vertical nativa la
atraviese) en cualquier posición de scroll de `.contenido`, en cualquier formulario que use la
plantilla "Portal de Tickets".

#### Scenario: Scroll hasta el final del contenido
- **WHEN** el usuario scrollea `.contenido` hasta el final en un formulario de la plantilla "Portal de
  Tickets"
- **THEN** `.top-bar` se sigue viendo completa, sin la scrollbar vertical nativa superpuesta ni
  atravesándola, en cualquier posición del scroll

### Requirement: Sin regresión en el comportamiento de scroll existente

El cambio de contenedor de scroll SHALL preservar el comportamiento de scroll ya existente
(velocidad, scroll suave si aplica, scroll horizontal) y no SHALL recortar ni ocultar contenido de
`.contenido` que antes era accesible mediante scroll de documento.

#### Scenario: Contenido previamente accesible sigue siendo accesible
- **WHEN** un formulario de la plantilla "Portal de Tickets" tenía contenido accesible mediante el
  scroll vertical del documento antes de este cambio
- **THEN** ese mismo contenido sigue siendo accesible mediante el scroll vertical de `.contenido`,
  sin recortes ni superposiciones nuevas
