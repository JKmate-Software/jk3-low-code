# correccion-url-enlace-ayuda Specification

## Purpose

Define que el enlace "Guias y ayuda" (y "Novedades") del sidebar del Portal de Tickets usa una ruta
relativa al HelpDesk, en vez de una URL absoluta con host/puerto hardcodeado, para que siempre
resuelva contra el dominio donde esté corriendo el portal sin depender de un host fijo que puede
quedar desactualizado.

## Requirements

### Requirement: Enlace de ayuda como ruta relativa

El sidebar del Portal de Tickets (armado en `crearListadoTiposReclamosMenu` de `plantilla.js`)
SHALL enlazar "Guias y ayuda" y "Novedades" mediante la ruta relativa `/abm/helpDesk`, sin host ni
puerto hardcodeado y sin distinción de URL por rol de usuario (`_usuario.DE_CREAR`). Esto aplica
tanto al sidebar completo como al sidebar reducido de la rama `propioLimitado` (usuario interno
tercerizado/externo).

#### Scenario: Usuario abre el enlace de ayuda desde el sidebar completo

- **WHEN** cualquier usuario (admin/dev o cliente) hace click en "Guias y ayuda" o "Novedades" del
  sidebar completo del Portal de Tickets
- **THEN** se abre en una pestaña nueva la ruta `/abm/helpDesk`, resuelta contra el dominio actual
  del portal

#### Scenario: Usuario abre el enlace de ayuda desde el sidebar reducido (propioLimitado)

- **WHEN** un usuario interno tercerizado/externo (`propioLimitado`) hace click en "Guias y ayuda"
  del sidebar reducido
- **THEN** se abre en una pestaña nueva la ruta `/abm/helpDesk`, resuelta contra el dominio actual
  del portal
