## Why

El avatar del header de la plantilla "Portal de Tickets" pintaba el color de perfil del usuario
logueado (`COLOR_PERFIL_JK`) llamando al webservice `PROC_GET_COLOR_PERFIL_USUARIO` en cada carga de
página del portal. Como la plantilla no es SPA (se re-ejecuta en cada navegación), ese dato -- que no
cambia durante la sesión -- se volvía a pedir por red en cada página, una llamada redundante sin
ningún beneficio.

## What Changes

- El IIFE `construirAvatarHeaderPerfil` de `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` ahora
  chequea primero `sessionStorage.getItem('_usuario_color')`: si hay un valor cacheado, pinta el
  avatar directo sin llamar al webservice.
- Si no hay valor cacheado, se llama una única vez a `PROC_GET_COLOR_PERFIL_USUARIO` (igual que antes)
  y el resultado se guarda en `sessionStorage` bajo la clave `_usuario_color` para que las siguientes
  páginas del portal lo reusen.
- El cache vive en `sessionStorage` (mismo mecanismo que ya usa esta plantilla para
  `sidebarCollapsed`): se limpia solo al cerrar la pestaña/sesión del browser o volver a loguearse, no
  tiene vencimiento manual.
- No se tocó la firma de `PROC_GET_COLOR_PERFIL_USUARIO` ni ningún otro consumidor del SP.

## Capabilities

### New Capabilities
- `portal_de_tickets/cache-color-perfil-avatar-header`: el portal pide el color de perfil del
  usuario logueado una sola vez por sesión (vía `sessionStorage`), en vez de en cada carga de página.

### Modified Capabilities
(ninguna -- no hay spec existente sobre el avatar/color de perfil del header)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (IIFE
  `construirAvatarHeaderPerfil`), archivo editado directo (código JS de un script ya existente, sin
  tools MCP de estructura).
- **Tools MCP usadas**: ninguna -- no hubo cambio de estructura de formulario/plantilla.
- **Cambios de BD**: sin cambios de esquema. `PROC_GET_COLOR_PERFIL_USUARIO` ya existía (agregado en
  `db-scripts/detalleTicket/aplicados/20261008-color-perfil-usuario-logueado.sql`) y no se modificó su
  firma ni su lógica.
- **Dependencias**: sin dependencias nuevas a declarar en `dependencias/dependencias.json` -- el
  webservice ya estaba linkeado a esta plantilla antes de este change.
