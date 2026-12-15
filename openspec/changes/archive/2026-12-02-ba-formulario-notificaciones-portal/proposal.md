**Tarea JKmate:** #7039 -- Crear formulario de Notificaciones con grilla agrupable (dropdown) y marcado de visto

## Why

Hoy las notificaciones agrupadas de un usuario solo se ven resumidas en la campanita del "Portal de
Tickets" (ej. "Tenés 3 mensajes nuevos en el ticket #456"), y el dropdown de la campanita es de solo
lectura. No existe ninguna pantalla que liste el historial completo de notificaciones (vistas y no
vistas), ni una forma de marcar como vista una notificación individual o un grupo completo sin entrar
al ticket. Además, la campanita ya tiene un botón "Ver todas las notificaciones" dejado como
placeholder sin funcionalidad, a la espera de este formulario.

## What Changes

- Se crea el formulario `abm/notificaciones` ("Notificaciones Portal", montado en
  `JK3-ADA/Forms/170771189-notificaciones`) con una grilla (`SELGRID`, clase `tabla-reducida`) que
  trae TODAS las notificaciones del usuario/cliente actual (vistas y no vistas, tope de 100).
- La grilla agrupa notificaciones con el mismo criterio que la campanita
  (`portal_de_tickets/campana-notificaciones`), generalizado a cualquier `TIPO_NOTIF`: mismo ticket +
  mismo `TIPO_NOTIF` en una sola fila; tipos distintos del mismo ticket NO se combinan.
- Columnas: una flechita (sin título) que expande/colapsa el detalle de una fila agrupada; el texto
  de la notificación (oración compuesta según `TIPO_NOTIF`, con el ticket como link); el título/
  asunto del ticket (no el número); la fecha más reciente del grupo; y una columna "Visto" con un
  tilde para marcar como vista la fila completa de un solo click.
- El link al ticket dentro del texto de la notificación va subrayado, en azul, y abre el ticket en
  una pestaña nueva (`target="_blank"`), yendo a `detalleTicket`/`detalleTicketInterno` según si el
  usuario es interno (`_usuario.DE_CREAR`).
- El detalle expandible de una fila agrupada (solo cuando el grupo tiene más de una notificación)
  expande la fila real de la grilla (no una ventana flotante), lista cada notificación individual con
  un avatar (iniciales + color de perfil si el remitente es un usuario interno, ícono genérico si no
  aplica), su texto (sin repetir el ticket, ya se entiende por la fila que lo contiene), su fecha y un
  botón para marcarla como vista individualmente. Si el grupo tiene más de 5 notificaciones, el
  detalle muestra como máximo 5 a la vez con scroll que siempre encastra en un ítem completo (nunca a
  mitad de uno).
- El nombre del remitente (`NOMBRE_REMITENTE`) muestra el nombre completo (no el alias/usuario), y
  cuando quien escribió el mensaje es una cuenta de portal de cliente (no un usuario interno), muestra
  el nombre del CLIENTE en vez del nombre de esa cuenta.
- La columna "Visto" marca como vistas TODAS las notificaciones del grupo de un solo click
  (`PROC_MARCAR_GRUPO_NOTIF_TICKET`, nuevo, recibe varios `COD_NOTIF_MENSAJE_TICKET` en una sola
  llamada). Sobre una fila sin agrupar, marca esa notificación puntual.
- **Modificado:** el botón "Ver todas las notificaciones" del dropdown de la campanita
  (`plantilla.html` de "Portal de Tickets"), hoy un placeholder sin handler, pasa a ser un link
  (`<a href="/abm/notificaciones">`) directo -- sin JS, la ruta es fija.

## Capabilities

### New Capabilities
- `notificaciones/grilla-notificaciones-agrupadas`: grilla de `abm/notificaciones` que trae todas las
  notificaciones (vistas y no vistas) del usuario/cliente actual, agrupadas por ticket+tipo, con
  texto compuesto por tipo, link al ticket, columna de ticket con su título, flechita de detalle
  expandible por grupo (con scroll por ítems completos a partir del sexto) y columna de marcado
  visto grupal con un tilde.
- `notificaciones/marcado-visto-individual-y-grupal`: acciones de marcar como vista una notificación
  individual (dentro del detalle expandible) o un grupo completo (columna "Visto" de la fila
  principal).

### Modified Capabilities
- `portal_de_tickets/campana-notificaciones`: se retira el requerimiento "Botón 'Ver todas las
  notificaciones' como placeholder sin funcionalidad" y se agrega en su lugar "Botón 'Ver todas las
  notificaciones' navega a abm/notificaciones" -- el botón deja de ser un placeholder y es un link
  directo al formulario nuevo.

## Impact

- **Formulario nuevo:** `JK3-ADA/Forms/170771189-notificaciones` (`abm/notificaciones`, "Notificaciones
  Portal") -- grilla `SELGRID`, columnas, eventos de formulario/grilla (`FORM_onLoad`,
  `onPintarCelda` a nivel de control de grilla).
- **Formulario/plantilla existente modificado:** `JK3-ADA/Plantillas/Portal de Tickets/`
  (`plantilla.html`) -- el botón "Ver todas las notificaciones" pasa de `<button>` a
  `<a href="/abm/notificaciones">`.
- **Formulario existente modificado (consumidor del webservice reutilizado):**
  `170421180-pruebaAdjuntos` -- su evento `FORM_onLoad` también llama a
  `PROC_LIST_NOTIF_MSJ_TICKET` y se actualizó para seguir pasando los 3 parámetros que el SP
  requiere.
- **Webservice reutilizado y ampliado:** `PROC_LIST_NOTIF_MSJ_TICKET` (listado de notificaciones por
  usuario/cliente) -- parámetro `P_INCLUIR_VISTAS` (default 0, preserva el comportamiento de la
  campanita) y columnas de salida `VISTA`, `TITULO_TICKET`, `COLOR_REMITENTE`; `NOMBRE_REMITENTE`
  resuelve nombre completo y, según `USUARIOS.DE_CREAR`, nombre del cliente del mensaje cuando el
  remitente no es un usuario interno.
- **Webservice reutilizado sin cambios:** `PROC_MARCAR_VISTA_NOTIF_TICKET` (marcar una notificación
  individual como vista).
- **Webservice nuevo:** `PROC_MARCAR_GRUPO_NOTIF_TICKET` -- marca como vistas todas las
  notificaciones de un grupo (varios `COD_NOTIF_MENSAJE_TICKET`, vía parámetro `BLOB` CSV) en una
  sola llamada, siguiendo la convención de "llamadas en bloque" de `jk3-javascript-conventions`
  (prohibido invocar `PROC_MARCAR_VISTA_NOTIF_TICKET` en loop).
- **Cambios de BD:** sí -- un stored procedure nuevo para marcado grupal
  (`PROC_MARCAR_GRUPO_NOTIF_TICKET`), más una modificación retrocompatible de
  `PROC_LIST_NOTIF_MSJ_TICKET` (parámetro/columnas nuevas, `NOMBRE_REMITENTE`/`COLOR_REMITENTE`
  resueltos vía `USUARIOS.DE_CREAR` y `MENSAJES_CLIENTES.COD_CLIENTE`). Ver `design.md` para el
  detalle completo. Sin cambios de tabla.
- **Dependencias declaradas** en
  `JK3-ADA/Forms/170771189-notificaciones/dependencias/dependencias.json`: `PROC_LIST_NOTIF_MSJ_TICKET`,
  `PROC_MARCAR_VISTA_NOTIF_TICKET`, `PROC_MARCAR_GRUPO_NOTIF_TICKET`.
