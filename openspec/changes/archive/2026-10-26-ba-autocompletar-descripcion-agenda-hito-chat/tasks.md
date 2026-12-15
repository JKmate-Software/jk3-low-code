## 1. Dependencia faltante

- [x] 1.1 Mostrarle al desarrollador la tabla de dependencia detectada (`PROC_GET_HITOS_TICKET_PORTAL`,
  webservice, usado desde `abm/agendaEventoTickets` pero no declarado en
  `JK3-ADA/Forms/170421186-agendaEventoTickets/dependencias/dependencias.json`) y esperar su
  confirmación explícita antes de continuar (ver `design.md - Decisión 3`).
- [x] 1.2 Tras la confirmación, linkear el webservice al formulario con
  `linkear_webservice_formulario` y verificar que aparece en `dependencias/dependencias.json` de
  `170421186-agendaEventoTickets`.
- [x] 1.3 Verificar con `consultar_parametros_webservice` (o `PARAMS_METODOS_WEBSERV`) los nombres
  reales de los parámetros registrados para `PROC_GET_HITOS_TICKET_PORTAL` (`design.md - Decisión
  4`) y confirmar que coinciden con `P_COD_RECLAMO`/`P_SOLO_VISIBLE_CLIENTE` antes de armar la
  llamada de la tarea 2.1.

## 2. Implementación del fallback

- [x] 2.1 En `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`
  (evento ya existente — editar el `.js` directo), dentro del callback de éxito de
  `PROC_GET_INFO_TICKET_PORTAL` en `iniciarAgendaEventoTickets`: cuando `PEDIDO_NORMALIZADO` sea
  nulo/vacío, invocar `WebserviceJKMT.Ejecutar("PROC_GET_HITOS_TICKET_PORTAL", { P_COD_RECLAMO:
  codReclamo, P_SOLO_VISIBLE_CLIENTE: 0 }, ...)` y setear `descripcionTicket` con el `TEXTO_HITO`
  de la primera fila con `ES_MENSAJE_CLIENTE === 1` (o `''` si no hay ninguna) — verificar leyendo
  el archivo editado y confirmando que la llamada no se dispara cuando `PEDIDO_NORMALIZADO` tiene
  contenido.
- [x] 2.2 Encadenar la llamada de 2.1 con `marcarOrigenResuelto()` (éxito o error) para no romper
  la sincronización existente con la selección inicial de `#panelAgendas` (`design.md - Decisión
  1`) — verificar releyendo el bloque editado y confirmando que `marcarOrigenResuelto()` se sigue
  llamando exactamente una vez por cada resolución del origen "ticket", con o sin fallback
  disparado.
- [x] 2.3 Manejar el error de `PROC_GET_HITOS_TICKET_PORTAL` sin bloquear la carga del formulario
  (mismo patrón de log/alerta que el resto del archivo) y continuar con `descripcionTicket = ''`.

## 3. Compilación y verificación

- [x] 3.1 Ejecutar `compilar_y_previsualizar` sobre `170421186-agendaEventoTickets` y confirmar
  `exitoso: true` antes de dar el cambio por terminado.
- [x] 3.2 Releer en frío `eventos/170421186-FORM_SCRIPTS.js` y confirmar que el bloque de 2.1-2.3
  quedó persistido tal como se editó.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): agregar o actualizar
  `playwright/specs/agendaEventoTickets.spec.js` con casos: (a) ticket con `PEDIDO_NORMALIZADO` no
  vacío → `#txtDescripcion` precargado con ese valor, sin depender del chat; (b) ticket con
  `PEDIDO_NORMALIZADO` vacío y con mensaje de cliente en el chat → `#txtDescripcion` precargado con
  el `TEXTO_HITO` del primer mensaje del cliente; (c) ticket con `PEDIDO_NORMALIZADO` vacío y sin
  ningún mensaje de cliente en el chat → `#txtDescripcion` queda vacío sin error.
- [x] 4.2 Verificación manual: confirmar con el desarrollador (captura o descripción explícita) un
  caso real de ticket con `PEDIDO_NORMALIZADO` vacío, comprobando en vivo que `#txtDescripcion` se
  precarga con el texto esperado del chat al abrir "Nuevo Evento" desde `abm/agendaEventoTickets`.
