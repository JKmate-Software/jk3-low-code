**Tarea JKmate:** #6551 — Renderizado de saltos de linea en mensajes/textos de TEXTAREA (chat y similares)

## Why

El texto que un usuario escribe con saltos de línea en un `TEXTAREA` (chat de hitos de un ticket,
comentarios de una tarea, cotizaciones internas) se guarda correctamente en la base (el `\n` viaja
bien), pero al mostrarse en pantalla se ve colapsado en una sola línea. Esto ocurre porque, según el
lugar, o bien se inserta el texto crudo en un `<span>`/`<div>` sin preservar saltos de línea, o bien
se usa `marked.parse(...)` sin la opción `breaks: true`, que por defecto no traduce un único `\n` a
un salto de línea visual (requiere la sintaxis Markdown de línea en blanco o doble espacio). El
relevamiento de este change confirma que el patrón se repite en varios formularios con chat/mensajes,
no solo en el caso ya detectado de `misTareas`.

## What Changes

- En `abm/detalleTicket` y `abm/detalleTicketInterno`: agregar `{ breaks: true }` a las llamadas a
  `marked.parse(...)` que renderizan el chat de hitos (`TEXTO_HITO`/`MENSAJE`), el panel de
  cotizaciones internas y el preview de pedido (`#prev-pedido`), para que un salto de línea simple se
  muestre como tal sin dejar de interpretar el resto del Markdown soportado.
- En `abm/misTareas`: el chat de comentarios de una tarea (`item.MENSAJE`, hoy insertado crudo en un
  `<span>`) SHALL mostrar los saltos de línea del mensaje guardado.
- En `abm/pruebaAdjuntos` (prototipo de chat `CHAT_PRUEBA`): el mismo ajuste sobre `m.MENSAJE`.
- Documentar, como parte del relevamiento pedido por la tarea, los lugares encontrados que ya
  renderizan bien (`misTareas` → `DESCRIPCION` de la tarea, vía `marked.parse(..., {breaks:true})`) y
  los descartados por no aplicar (ver Impact).

## Capabilities

### New Capabilities
- `detalle_ticket/markdown-en-chat-hitos`: Markdown básico + preservación de saltos de línea simples
  en el chat de hitos y el preview de pedido de `abm/detalleTicket` (hoy implementado en código pero
  sin spec propio; se documenta en paralelo al ya existente de `detalle_ticket_interno`).
- `misTareas/salto-linea-mensaje-chat`: preservación visual de los saltos de línea en el chat de
  comentarios del modal de detalle de tarea de `abm/misTareas`.
- `prueba_adjuntos/salto-linea-mensaje-chat-prueba`: mismo comportamiento en el prototipo de chat
  `CHAT_PRUEBA` de `abm/pruebaAdjuntos`.

### Modified Capabilities
- `detalle_ticket_interno/markdown-en-chat-hitos`: agrega el requisito de que los saltos de línea
  simples del texto Markdown (chat de hitos, panel de cotizaciones internas y preview de pedido) se
  vean como tales, sin dejar de interpretar negrita/listas/encabezados/separadores ya soportados.

## Impact

**Código afectado:**
- `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` — línea ~58
  (`$("#prev-pedido").html(marked.parse(pedido))`) y línea ~543 (`marked.parse(hito.TEXTO_HITO)` en
  `contenedor-texto-mensaje`): agregar `{ breaks: true }`.
- `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` — línea ~174
  (`marked.parse(pedido)`), línea ~775 (`construirMensaje`, clase `markdown-hito`) y línea ~1372
  (`construirCardCotizacionInterna`, dentro de `renderizarPanelCotizacionesInternas` /
  `#contenedor-cotizaciones-internas`): agregar `{ breaks: true }` en las tres.
- `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js` — línea ~2041, chat de
  comentarios de tarea (`item.MENSAJE` en `<span class="small text-dark fw-medium">`): preservar
  saltos de línea (CSS `white-space` o reemplazo por `<br>`, a definir en `design.md`). Sin tocar las
  líneas ~689/693/696, que ya usan `marked.parse(tarea.DESCRIPCION || '', { breaks: true })`
  correctamente.
- `JK3-ADA/Forms/170421180-pruebaAdjuntos/eventos/170421180-FORM_onLoad.js` — línea ~360,
  `chatPruebaPintarMensajes()` (`$("<div>").text(m.MENSAJE).html()`): preservar saltos de línea
  manteniendo el escape de HTML ya existente.

Ningún cambio requiere tools MCP de estructura (`crear_control`/`modificar_control`/etc.): es
exclusivamente edición directa del `.js` de eventos ya existentes (permitido por `CLAUDE.md` del
repo). Sin cambios de esquema de base de datos ni de stored procedures/webservices/browsers/reportes.
Sin dependencias nuevas a declarar en `dependencias/dependencias.json`.

**Formularios relevados y descartados** (no renderizan HTML desde un `TEXTAREA` de
mensaje/comentario/descripción, o cargan el valor con `.val()` en vez de insertarlo como HTML):
`dashboardTicketsInterno` (`alerta.MENSAJE` es una alerta de sistema, no un comentario de usuario),
`dashboardDesarrollo`, `agendaEventoTickets` (`evento.DESCRIPCION` se carga con `.val()`),
`control_horarios_desarrolladores` (`DESCRIPCION` va a un control de calendario de terceros),
`usuarios`.
