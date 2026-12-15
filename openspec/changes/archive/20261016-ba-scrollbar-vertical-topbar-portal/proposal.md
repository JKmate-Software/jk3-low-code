**Tarea JKmate:** #6348 -- Scrollbar vertical del portal atraviesa la topbar en todos los formularios

## Why

En todos los formularios del Portal de Tickets, la scrollbar vertical nativa del navegador recorre
toda la altura de la ventana, incluyendo la topbar fija (`.top-bar`) con el logo, el título del
módulo y el usuario logueado. Esto rompe visualmente la terminación del header, que debería quedar
siempre completo y sin la barra de scroll superpuesta.

## What Changes

- El layout compartido del Portal de Tickets (`.top-bar`, `.contenido`, `#wrapper`) pasa a scrollear
  solo el contenedor de contenido debajo de la topbar, en vez de dejar que `html`/`body` scrolleen el
  documento completo.
- `html`/`body` dejan de generar scroll vertical propio; el área con scroll vertical nativo pasa a ser
  el contenedor de contenido (`.contenido`), que ocupa el alto disponible debajo de la topbar.
- Sin cambios en la lógica de scroll en sí (scroll suave, scroll horizontal, atajos) ni en el diseño
  visual de topbar/sidebar — solo el encuadre de dónde arranca la scrollbar.

## Capabilities

### New Capabilities
- `portal_de_tickets/scroll-contenido-bajo-topbar`: el scroll vertical nativo del navegador se aplica
  exclusivamente al contenedor de contenido debajo de la topbar fija, en todos los formularios que usan
  la plantilla "Portal de Tickets".

### Modified Capabilities
(ninguna — no hay requirements existentes de otra capability que cambien)

## Impact

- **Código afectado**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (reglas `.top-bar`,
  `.contenido`, `#wrapper`, `html`, `body` del layout compartido) y, si hace falta ajustar estructura,
  `JK3-ADA/Plantillas/Portal de Tickets/plantilla.html`. Es una plantilla compartida: el cambio impacta
  a todos los formularios que la usan, no un formulario puntual.
- **Tools MCP**: ninguna — es edición de CSS/HTML de una Plantilla ya tomada en esta instancia, sin
  cambios de estructura de controles/eventos de un formulario (no aplica `crear_control`/
  `modificar_control`/eventos).
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna a declarar en `dependencias.json` (no es un formulario individual).
