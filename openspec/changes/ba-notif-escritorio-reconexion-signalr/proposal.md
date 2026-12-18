## Why

La notificación de escritorio del Portal de Tickets (checkbox "Habilitar notificaciones de escritorio"
en `abm/perfil_usuario_tickets`, feature de `ba-notificaciones-escritorio-portal-tickets`) no llega
cuando la pestaña del navegador queda oculta en segundo plano por un rato largo, en cualquier
formulario del Portal — justo el escenario para el que existe la feature. La conexión de SignalR
(`ControlesChat`, usada para recibir las notificaciones en vivo) se cae sola mientras la pestaña está
oculta y nada la reconecta, porque el cliente no tiene reconexión automática habilitada.

## What Changes

- Agregar `.withAutomaticReconnect()` al `HubConnectionBuilder` de `ControlesChat` en los 10
  formularios que tienen su propia copia de `api/cControlesChat.js`, para que el cliente de SignalR
  reintente la conexión solo si se cae (navegador, red, pestaña en segundo plano).
- Agregar un handler `connection.onreconnected(...)` en esos mismos 10 archivos que vuelva a registrar
  la identidad del usuario (`connection.invoke("SetUsers", usuario)`) contra la nueva conexión, porque
  una reconexión de SignalR trae un `connectionId` nuevo del lado del servidor que necesita
  re-asociarse a esa identidad (mismo criterio que ya usa `reconectarCampanaNotificaciones()` en
  `plantilla.js`: `"U"+COD_USUARIO`, y `"C"+COD_CLIENTE` si aplica).
- Sin cambios en `plantilla.js`: el listener de `visibilitychange` y `reconectarCampanaNotificaciones()`
  siguen como están — siguen siendo necesarios para que la pestaña que el usuario tiene en foco
  "reclame" la identidad como conexión vigente ante el hub cuando trabaja con varias pestañas abiertas
  a la vez.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

Ninguna — no cambia el comportamiento observable descrito en
`specs/portal_de_tickets/notificacion-escritorio` (la notificación sigue disparando bajo las mismas
condiciones ya documentadas: preferencia habilitada, permiso del navegador concedido, pestaña oculta o
sin foco). Es un fix de confiabilidad de la entrega en vivo (la conexión que alimenta esa lógica no se
estaba manteniendo viva), no un requirement nuevo o distinto. `skip_specs: true` en `.openspec.yaml`.

## Impact

- **Formularios afectados** (10, cada uno con su propia copia de `api/cControlesChat.js`,
  confirmadas idénticas entre sí por diff):
  - `abm/dashboardTicketsInterno` (170421174)
  - `abm/dashboardDocumentacionProcesos` (170771186)
  - `abm/emisionreclamo` (170421171)
  - `abm/procesos_proyectos` (1111111644)
  - `abm/areas_proyectos` (1111111525)
  - `abm/misTickets` (170421172)
  - `abm/dashboardDetallexDesarrollador` (170771187)
  - `abm/sprints_tareas_actividades` (1111210178)
  - `abm/proyectos` (170771188)
  - `abm/misTicketsInterno` (170421179)
- **Tools MCP**: ninguna — no hay tool de "editar archivo api/" de un formulario; es edición directa
  de archivo, igual que el código de un evento ya existente. No toca `form.json`/`form.html`, no agrega
  controles ni eventos.
- **Cambios de BD**: ninguno.
- **Dependencias**: sin dependencias nuevas a declarar en `dependencias/dependencias.json` en ninguno
  de los 10 formularios.
- **`JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`**: no se modifica (ver "What Changes").
- **Migración pendiente**: no aplica — este change no toca ningún objeto de base de datos, así que no
  deja nada pendiente de migrar a ClienteFlutterMigraciones.
