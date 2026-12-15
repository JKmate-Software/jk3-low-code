## 1. Relevamiento previo

- [x] 1.1 Ubicar en `eventos/170421183-FORM_SCRIPTS.js` la función que puebla el panel "Datos de la
  tarea" al abrir `verDetalleTarea(codAsignacion)` (la que hoy completa `#estado-ticket`,
  `#prioridad-ticket`, `#fila-etiqueta-ticket`, etc.) y confirmar el nombre exacto de la función y
  el objeto/respuesta de donde sale `NRO_TICKET` para esa tarea. Verificación: cita textual de la
  función y la línea donde está disponible `NRO_TICKET` en ese contexto.

## 2. Estructura del control (HTMLBOX)

- [x] 2.1 Con la tool MCP `modificar_control` sobre `CONTROL_FORM_17042391`, agregar al `TEXTO` del
  HTMLBOX una fila "Ticket" (`id="fila-ticket"`, siempre visible -- a diferencia de
  `fila-etiqueta-ticket`, esta fila nunca se oculta) con un `<a id="btn-ticket">` que envuelve un
  `<div class="icon-corner-down-right d-none">` (ícono "entrar", a la izquierda, oculto sin ticket)
  seguido de un `<span class="texto-ticket">` (número/"-"). El JS (3.1) agrega `btn btn-primary
  btn-sm d-inline-flex align-items-center gap-1` solo cuando hay ticket (centrado + ícono visible);
  sin ticket queda como texto plano "-", mismo criterio que el resto de las filas del panel.
  Ajustado varias veces a pedido del desarrollador (badge→btn, btn siempre visible→solo con ticket,
  centrado + ícono, chevron-right→corner-down-right a la izquierda). Verificación:
  `modificar_control` responde sin error.
- [x] 2.2 Ejecutar `compilar_y_previsualizar` y, con una lectura fresca de `form.json`/`form.html`,
  confirmar que `CONTROL_FORM_17042391` incluye el nuevo markup (`fila-ticket`/`btn-ticket`) y que
  el resto de las filas existentes del panel no se vieron afectadas. Verificación: coincidencia
  textual del nuevo HTML en `form.html`.

## 3. Lógica de evento (JS existente)

- [x] 3.1 En la función identificada en 1.1, agregar la lógica que completa `#btn-ticket` según
  `NRO_TICKET`: con ticket, agrega clases `btn btn-primary btn-sm d-inline-flex align-items-center
  gap-1` + `href` a `detalleTicketInterno` + texto del `.texto-ticket` = número + ícono
  `.icon-corner-down-right` visible; sin ticket, quita esas clases y el `href`, texto = "-" e ícono
  oculto. La fila `#fila-ticket` ya no se oculta. Verificación: lectura del diff del `.js` mostrando
  la rama condicional.
- [x] 3.2 Mecanismo real confirmado en este mismo formulario (`.btn-ver-ticket` en
  `cargarPendientes()`, `eventos/170421183-FORM_SCRIPTS.js:639`): navegación vía atributo `href`
  seteado por jQuery sobre un `<a>` apuntando a `/abm/detalleTicketInterno?nroTicket=...`, sin
  función intermedia ni binding de click. Se aplicó el mismo patrón para `#btn-ticket` (ver 3.1)
  en vez de declarar `irADetalleTicket()` — cumple el requirement de "elemento clickeable que
  redirige a detalleTicketInterno con el NRO_TICKET" con el mecanismo ya establecido en el
  formulario, consistente con la convención existente. Verificación: lectura del código (3.1) +
  precedente citado.
- [x] 3.3 Ejecutar `compilar_y_previsualizar` nuevamente (lote final) y confirmar `exitoso: true`
  antes de dar el cambio por terminado.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar o crear `playwright/specs/misTareas.spec.js` con un caso que abra el detalle de
  una tarea con `NRO_TICKET` cargado y verifique que la fila "Ticket" es visible con el número
  correcto.
- [x] 4.2 Agregar un caso que abra el detalle de una tarea sin `NRO_TICKET` y verifique que la fila
  "Ticket" se muestra igual, con texto plano "-" y sin clase `btn-primary`/`href` (sin botón,
  ajustado a pedido del desarrollador).
- [x] 4.3 Agregar un caso que verifique que el `href` del botón de ticket apunta a
  `detalleTicketInterno` con el número de ticket esperado (mismo patrón ya usado en el repo para
  links de navegación -- `toHaveAttribute('href', ...)`, ver 3.2).

## 5. Verificación manual

- [x] 5.1 Confirmado por el desarrollador en conversación ("listo") tras los ajustes de estilo
  (badge→btn, siempre visible, centrado, ícono `icon-corner-down-right` a la izquierda) — fila
  "Ticket" integrada correctamente al panel "Datos de la tarea".
