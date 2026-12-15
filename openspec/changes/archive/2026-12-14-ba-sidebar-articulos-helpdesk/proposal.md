**Tarea JKmate:** #7196 - Plataforma de tickets: agregar opción "Artículos Helpdesk" en el sidebar

## Why

El sidebar del Portal de Tickets ya da acceso admin-only a los ABM de "Clientes" y "Usuarios"
(sección "Administración"), pero no tiene acceso directo al ABM de Artículos Helpdesk
(`/abm/articulosHelpdesk`), que hoy solo puede abrirse tipeando la URL a mano.

## What Changes

- Agregar en el sidebar del Portal de Tickets (plantilla `Portal de Tickets`), sección
  "Administración", un tercer ítem "Artículos Helpdesk" (`/abm/articulosHelpdesk`), inmediatamente
  debajo de "Usuarios", visible con el mismo gate admin-only (`esAdmin`) que ya usan "Clientes" y
  "Usuarios" — es decir, solo en el portal interno (JKMate), nunca en el portal de clientes.
- El formulario `abm/articulosHelpdesk` **no se modifica** — este change solo agrega su entrada de
  navegación.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `portal_de_tickets/sidebar-admin-clientes-usuarios`: se agrega un tercer ítem "Artículos
  Helpdesk" (`/abm/articulosHelpdesk`) a la sección "Administración", con el mismo gate admin-only y
  el mismo patrón de markup/navegación que "Clientes" y "Usuarios".

## Impact

- **Plantilla afectada**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` — edición directa de
  la función `crearListadoTiposReclamosMenu()` (no es un formulario Low-Code generado, es código
  fuente editable), agregando un tercer `<a class="nav-link">` dentro del bloque
  `esAdmin ? ... : ''` de la sección "Administración" (líneas ~661-667), inmediatamente después del
  ítem "Usuarios".
- **Formulario `abm/articulosHelpdesk`**: sin cambios — no está tomado en esta instancia y no hace
  falta tomarlo, solo se referencia su ruta desde el sidebar.
- **Cambios de BD**: sin cambios de esquema. No hay DDL ni INSERT directo involucrado.
- **Dependencias nuevas**: ninguna.
