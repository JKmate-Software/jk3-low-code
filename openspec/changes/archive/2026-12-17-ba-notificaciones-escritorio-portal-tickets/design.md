## Context

Ver `proposal.md` - Why. Dos piezas ya existentes que este change conecta:

- `abm/perfil_usuario_tickets`: panel "Datos del usuario" (control `PERFIL_FOTO` + campos reales,
  ver `perfil_usuario_tickets/panel-datos-usuario-real`), cargado por `onLoad` vía un webservice
  propio. No se investigó todavía si ya persiste alguna preferencia de usuario reutilizable
  (columna existente) o si hace falta una nueva en la tabla de usuario del portal — queda para el
  arranque de `jkmate-apply` (ver tasks.md).
- `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`: `revisarNotificacionesParaToast(esSemilla)`
  (línea 456) recibe notificaciones nuevas vía `PROC_LIST_NOTIF_MSJ_TICKET` y, en su `forEach`
  (línea 468-476), suprime el toast solo para `TIPO_NOTIF === 1` si el ticket está abierto en vivo,
  y si no lo suprime llama a `dispararToastNotif(n)`. `textoToastNotif(n)` (línea 364) da el texto
  plano por `TIPO_NOTIF`, reutilizable tal cual como cuerpo de `new Notification(...)`.

## Goals / Non-Goals

**Goals:**
- Reusar `textoToastNotif(n)` como única fuente de contenido, para que un `TIPO_NOTIF` nuevo
  funcione sin tocar este mecanismo (igual criterio que ya exige el toast).
- Mantener el toast y la notificación de escritorio como mecanismos independientes: distinta
  condición de disparo, ninguno se apoya en el estado del otro salvo compartir el mismo evento de
  entrada (el `forEach`).

**Non-Goals:**
- Service Worker / Web Push para navegador cerrado (fuera de alcance, ver proposal.md).
- Configuración granular por `TIPO_NOTIF` (un solo check).
- Tocar el criterio de supresión de toast existente (línea 472-474): se lee, no se modifica.

## Decisions

- **Dónde persistir la preferencia**: se decide al implementar, revisando primero si
  `abm/perfil_usuario_tickets` ya tiene una columna de preferencia de usuario equivalente
  (`AGENTS.md` del formulario + `obtener_estado_formulario`/`get_dependencies`) antes de asumir que
  hace falta una columna nueva. Si hace falta, el DDL va en
  `db-scripts/perfil_usuario_tickets/pendientes/` con su SP de alta, siguiendo el contrato
  RESULTADO/MENSAJE_ERROR de `firebird-conventions`. Se deja como decisión abierta de
  implementación (no cambia specs ni tasks de alto nivel: cualquiera de las dos opciones persiste
  "habilitada sí/no" por usuario).
- **Punto de enganche único en el forEach, no un listener aparte**: se evaluó escuchar el mismo
  evento SignalR (`onNotifMsjTicketRecibido_*`) por separado para la notificación de escritorio, pero
  se descarta — `revisarNotificacionesParaToast` ya centraliza todas las notificaciones nuevas
  (semilla y en vivo) y ya resuelve el texto por tipo; duplicar el listener duplicaría también la
  lógica de `textoToastNotif` y arriesgaría desincronizarse a futuro.
- **Criterio de foco/visibilidad en el momento del disparo, no cacheado**: `document.visibilityState`
  y `document.hasFocus()` se evalúan en el momento de cada notificación entrante (dentro del
  `forEach`), no una vez al cargar la plantilla, porque el usuario puede cambiar de pestaña en
  cualquier momento entre una notificación y otra.
- **No verificar permiso al guardar, solo al tildar**: la preferencia persistida no se revalida
  contra `Notification.permission` en cada disparo del `forEach` más que leyendo el valor actual del
  navegador (no hay forma de persistir el permiso del navegador en el servidor; es un estado
  puramente del lado cliente). Si el usuario revoca el permiso manualmente desde la configuración
  del sitio después de habilitarlo, el `forEach` deja de disparar notificaciones (permission ya no es
  `"granted"`) aunque la preferencia siga guardada como habilitada — no se agrega una revalidación
  activa de ese caso, consistente con que la Notification API no ofrece un evento de cambio de
  permiso confiable multi-browser.

## Risks / Trade-offs

- [Riesgo] El usuario revoca el permiso del navegador manualmente (fuera del checkbox) y la
  preferencia queda "habilitada" en la base sin que se disparen notificaciones → Mitigación: no
  bloqueante para este change (ver Non-Goals); el peor caso es que deja de notificar silenciosamente,
  igual que si hubiera cerrado el navegador.
- [Riesgo] Dos pestañas abiertas de la misma identidad: `campana-notificaciones` ya documenta que el
  hub SignalR es 1 a 1 por identidad y una pestaña en segundo plano puede no recibir el evento hasta
  volver a foco → Mitigación: ninguna adicional, es la misma limitación conocida; la notificación de
  escritorio depende del mismo canal y hereda esa limitación tal cual.
