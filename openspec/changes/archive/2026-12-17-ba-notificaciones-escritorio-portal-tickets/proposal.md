**Tarea JKmate:** #7332 -- Notificaciones de escritorio en perfil_usuario_tickets + portal de tickets

## Why

Los usuarios de "Portal de Tickets" solo se enteran de novedades (mensajes nuevos, cambios de
estado, presupuestos resueltos, asignaciones, agendamientos) si tienen la pestaña del portal
abierta y a la vista: hoy el único aviso en vivo es el toast `BSNotify` (ver
`portal_de_tickets/toast-notificacion-recibida`), que no llega si el usuario está en otra pestaña o
con el navegador minimizado. Se pide una notificación de escritorio nativa (Notification API) que
avise aunque el usuario no esté mirando esa pestaña, opcional por usuario y sin duplicar lógica por
tipo de notificación.

## What Changes

- Nuevo control checkbox "Habilitar notificaciones de escritorio" en `abm/perfil_usuario_tickets`,
  debajo del panel "Datos del usuario", que:
  - Pide permiso con `Notification.requestPermission()` al tildarse (si el estado es `default`).
  - Si se concede, dispara una `Notification` de prueba (icono `/images/isotipoJakemate.png`) y
    persiste la preferencia como habilitada.
  - Si se rechaza el permiso, no persiste la preferencia como habilitada (evita estado
    inconsistente entre preferencia guardada y permiso real del navegador).
- En la plantilla "Portal de Tickets" (`plantilla.js`), el `forEach` de
  `revisarNotificacionesParaToast` (línea 468) dispara además, en paralelo a
  `dispararToastNotif(n)`, una `Notification` nativa equivalente (mismo texto de
  `textoToastNotif(n)`), de forma genérica para cualquier `TIPO_NOTIF` presente o futuro, cuando:
  (a) la preferencia del usuario está habilitada, (b) el permiso del navegador está concedido, y
  (c) `document.visibilityState === "hidden" || !document.hasFocus()`.
- La notificación de escritorio es independiente de la supresión de toast por ticket abierto en
  vivo (`window.ticketAbiertoEnVivoCodReclamo`): esa supresión sigue siendo exclusiva del toast.

Fuera de alcance: notificaciones push/Service Worker con el navegador cerrado; configuración
granular por tipo de notificación (es un solo check, todo o nada).

## Capabilities

### New Capabilities
- `perfil_usuario_tickets/preferencia-notificaciones-escritorio`: checkbox de preferencia,
  flujo de permiso del navegador y persistencia consistente con el permiso real.
- `portal_de_tickets/notificacion-escritorio`: disparo genérico de `Notification` nativa desde el
  mecanismo de toasts existente, con su propio criterio de foco/visibilidad, independiente de la
  supresión de toast por ticket abierto.

### Modified Capabilities
(ninguna — no cambia el comportamiento ya cubierto por `toast-notificacion-recibida` ni por
`panel-datos-usuario-real`; ambos siguen funcionando igual, el checkbox se agrega debajo sin tocar
sus requirements)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/abm-perfil_usuario_tickets/` (ruta exacta a confirmar en el VFS): nuevo control
    checkbox vía `crear_control`, con su evento (`onClick`/`change` según
    `skills/esquema-eventos.json` del formulario) para pedir permiso, probar y persistir.
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (y posiblemente `.html` si hace falta algún
    elemento de soporte): edición directa del evento existente en el `forEach` de
    `revisarNotificacionesParaToast` (línea 468), agregando el disparo de `Notification` en
    paralelo a `dispararToastNotif(n)`.
- **Tools MCP**: `crear_control`/`crear_evento_control` (o `modificar_control` si ya existe un
  lugar equivalente) en `abm/perfil_usuario_tickets`; edición de archivo `.js` existente en la
  plantilla (evento ya existente, no se crea con `crear_evento_*`).
- **Cambios de BD**: pendiente de confirmar al implementar si `abm/perfil_usuario_tickets` ya
  persiste alguna preferencia de usuario reutilizable, o si hace falta una columna nueva (ver
  Análisis de la tarea #7332); si hace falta, el SP/DDL de alta queda en
  `db-scripts/perfil_usuario_tickets/pendientes/`.
- **Dependencias**: ninguna dependencia nueva de webservice/browser/reporte prevista — el checkbox
  usa el mismo webservice de carga/guardado ya existente del panel de datos del usuario, si ese
  webservice expone (o se amplía para exponer) la preferencia; a confirmar al implementar.
