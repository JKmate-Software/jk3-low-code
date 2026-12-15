## Context

Ver `proposal.md` - Why. Los tres puntos viven en el mismo formulario (`abm/agendaEventoTickets`,
`COD_PROCESO_SISTEMA_CONTROL` 170421186) y mayormente en el mismo archivo de evento
(`eventos/170421186-FORM_SCRIPTS.js`), pero son técnicamente independientes entre sí. El cálculo de
alto del calendario (`calcularAltoMaximoDisponible()`/`aplicarAlturasDisponibles()`, ~línea 61) ya
tiene un comentario en el propio código documentando un bug conocido de FullCalendar 4.4.0 al llamar
`calendar.setOption(...)` después de creado el calendario -- cualquier cambio en esa zona debe
respetar esa restricción. `modoabm` ya existe como mecanismo de framework compartido
(`api/cABMForm.js`, leído con `RequestJKMT.Query.get("modoabm")`), pero ese archivo no se modifica: la
lógica nueva se agrega en los eventos propios del formulario.

## Goals / Non-Goals

**Goals:**
- Resolver los tres puntos sin tocar `api/cABMForm.js` ni ningún otro framework compartido entre
  formularios.
- Mantener el comportamiento actual intacto cuando no se usa `modoabm` (uso normal del formulario).

**Non-Goals:**
- Rediseñar el layout general del panel Calendario/Agendas más allá de evitar el scroll de página.
- Generalizar la vista "solo agendar" como un mecanismo reutilizable por otros formularios (queda
  resuelto puntualmente en los eventos de este formulario).

## Decisions

**Apertura de ticket (`#btnVerTicket`)**: cambiar `window.location.href = url` por
`window.open(url, '_blank')` en el handler existente (líneas 409-414). Es el cambio mínimo que
cumple el requisito; no se evaluaron alternativas (ej. abrir en un modal/iframe propio) porque el
pedido es explícito sobre "ventana nueva" y el destino (`/abm/detalleTicketInterno`) es una página
completa de otro formulario, no apta para embeberse en un modal.

**Coordinación de alto entre `#panelCalendarioAgenda` y `#panelAgendas`**: en vez de introducir un
límite de alto fijo e independiente para `#panelAgendas`, reutilizar el mismo valor que ya calcula
`calcularAltoMaximoDisponible()` para el calendario y aplicarlo también como `max-height` (con
scroll interno propio) de `#panelAgendas`, dentro de `aplicarAlturasDisponibles()`. Alternativa
descartada: fijar un `max-height` en CSS a mano (ej. vía estilos en línea) -- se descarta porque no
se adapta a distintos altos de ventana y porque `CLAUDE.md` prohíbe anchos/altos fijos fuera de la
propiedad `RESPONSIVE` salvo que sea estrictamente necesario vía JS para un cálculo dinámico como
este (que ya es el patrón existente en este mismo archivo). Debe verificarse en DevTools si la causa
real también incluye el margen negativo de `#calendarWrapper` (form.html línea 47) antes de descartarla
del todo, pero el fix principal pasa por igualar los altos de ambos paneles.

**Vista embebida (`modoabm`)**: leer `RequestJKMT.Query.get("modoabm")` desde
`eventos/170421186-FORM_ONLOAD.js` (mismo punto donde ya se llama `setBreadcrumb(...)`) y, si el
valor es distinto de `"0"`, ocultar por jQuery los elementos de topbar/sidebar del sitio, el
breadcrumb y el control Título JK3 "Mi agenda". No se modifica `api/cABMForm.js` -- ese archivo sigue
usándose solo para ocultar los botones de la barra de acciones del ABM genérico, sin relación con
este pedido.

## Risks / Trade-offs

- [Los selectores exactos de topbar/sidebar del sitio no son visibles desde este checkout de
  formulario -- pertenecen al layout general] → confirmar con DevTools antes de implementar
  (ver Open Questions); si cambian en una actualización futura del layout general, el ocultamiento
  podría dejar de funcionar silenciosamente.
- [Igualar el alto de `#panelAgendas` al del calendario podría recortar agendas visibles sin dar
  indicio de que hay más contenido] → usar scroll interno (no `overflow: hidden`) en `#panelAgendas`
  cuando se aplique el límite de alto, igual que ya hace el calendario con su grilla horaria.

## Open Questions

- Selectores CSS/IDs exactos de topbar y sidebar del sitio (pertenecen al layout general, no a este
  formulario) -- confirmar con DevTools durante la implementación. No cambia el comportamiento
  esperado (ambos deben ocultarse en modo embebido), solo el selector concreto a usar.
