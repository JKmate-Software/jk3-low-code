## 1. Implementación

- [x] 1.1 En `abm/agendaEventoTickets`, usar la tool MCP `modificar_control` sobre el control HTMLBOX
      `CONTROL_CALENDARIO_MODAL` para cambiar, dentro de su HTML embebido, el atributo `rows` del
      `<textarea id="txtDescripcion">` de `3` a `6`, y agregar la regla CSS
      `#modalNuevoEvento textarea.form-control { height: 150px; }` en el mismo `<style>` embebido del
      control (el `rows` solo no alcanza: `.form-control` de Bootstrap 4 fija una altura de una sola
      línea que lo anula), sin tocar ningún otro campo de `#modalNuevoEvento`, incluida la fila
      `#filaTicketAsociado` y `#btnVerTicket`.
- [x] 1.2 Ejecutar `compilar_y_previsualizar` y esperar `exitoso: true`.
- [x] 1.3 Releer en frío `form.html` (buscando `txtDescripcion` puntualmente, no listando el árbol
      completo) para confirmar que el `<textarea id="txtDescripcion">` quedó con `rows="6"` y que el
      resto de la modal (`#filaTicketAsociado`, `#txtNroTicket`, `#txtClienteTicket`,
      `#txtContactoTicket`, `#btnVerTicket`) no cambió.

## 2. Testing automatizado (Playwright)

- [x] 2.1 En `playwright/specs/agendaEventoTickets.spec.js`, agregar (o extender un caso existente
      que ya abra `#modalNuevoEvento`) una aserción de que `#txtDescripcion` tiene el atributo
      `rows="6"`, tanto al abrir la modal de alta de un evento nuevo como al abrir la modal de un
      evento existente.

## 3. Verificación manual

- [x] 3.1 Con `abrir_vista_previa_formulario`/`capturar_vista_previa_formulario` (o el navegador),
      abrir `#modalNuevoEvento` para un alta nueva y para un evento existente con ticket asociado, y
      confirmar visualmente que el textarea de Descripción se ve más alto que antes y que la fila de
      ticket (`#filaTicketAsociado`, `#btnVerTicket`) sigue bien alineada. Pedir confirmación
      explícita del desarrollador (con captura si es posible) antes de dar la tarea por terminada.
      Confirmado por el desarrollador: "si ahora si se ve bien".
