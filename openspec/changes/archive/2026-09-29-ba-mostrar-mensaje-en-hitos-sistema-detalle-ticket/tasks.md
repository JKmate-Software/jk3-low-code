## 1. Preparación

- [x] 1.1 Tomar en inspección/edición el formulario `abm/detalleTicket` (vista cliente) y leer su
  `AGENTS.md` antes de tocar nada, y verificar con `obtener_estado_formulario` el evento
  `FORM_SCRIPTS` (y `FORM_ONLOAD` si corresponde) que consume `PROC_GET_HITOS_TICKET_PORTAL`, para
  confirmar el nombre real de la función de renderizado del timeline y su HTML actual.
- [x] 1.2 Repetir 1.1 para `abm/detalleTicketInterno` (vista admin).

## 2. Implementación — vista cliente (`abm/detalleTicket`)

- [x] 2.1 En el `.js` del evento identificado en 1.1, modificar la función que arma el timeline de
  hitos: cuando la fila tenga `ES_HITO_SISTEMA = 1`, además de renderizar `TEXTO_HITO` (sin cambios),
  agregar un bloque con el mensaje original (`MENSAJE_EDITADO` si no está vacío, si no `MENSAJE`)
  solo cuando ese campo tenga contenido no vacío (ver spec `detalle_ticket/mensaje-en-hito-sistema`,
  escenarios "con mensaje asociado" y "sin mensaje asociado"). Editar directo el `.js` del evento
  existente (no usar tools de creación de evento, ya existe).
- [x] 2.2 Verificar que el bloque de mensaje use `MENSAJE_EDITADO` con prioridad sobre `MENSAJE`
  cuando ambos tengan contenido (escenario "Mensaje editado tiene prioridad sobre el original").
- [x] 2.3 Verificar que las filas que no son hito de sistema (`ES_HITO_SISTEMA = 0`, mensajes
  normales) sigan renderizando exactamente igual que antes (sin duplicar el mensaje).

## 3. Implementación — vista admin (`abm/detalleTicketInterno`)

- [x] 3.1 Repetir 2.1 sobre el `.js` del evento identificado en 1.2 para
  `detalle_ticket_interno/mensaje-en-hito-sistema`.
- [x] 3.2 Repetir 2.2 para esta vista.
- [x] 3.3 Repetir 2.3 para esta vista.

## 4. Verificación post-cambio

- [x] 4.1 Llamar `compilar_y_previsualizar` para ambos formularios tras los cambios y confirmar
  `exitoso: true`, y releer en frío el `form.html`/`form.json` de cada uno buscando el control del
  timeline afectado (no listar el árbol completo).

## 5. Testing automatizado (Playwright)

- [x] 5.1 Crear/actualizar `playwright/specs/detalleTicket.spec.js`: caso que abre el detalle del
  ticket #74783 (o uno equivalente con una fila `ES_HITO_SISTEMA = 1` con mensaje asociado) y
  verifica que el timeline muestra tanto el hito ("Ticket asignado a...") como el mensaje original.
- [x] 5.2 Crear/actualizar `playwright/specs/detalleTicketInterno.spec.js` con el mismo caso para la
  vista admin.
- [x] 5.3 Agregar caso en ambos specs para una fila con `ES_HITO_SISTEMA = 1` sin mensaje asociado,
  verificando que no aparece un bloque de mensaje vacío.

## 6. Testing con Claude in Chrome

- [x] 6.1 Abrir el detalle del ticket #74783 en ambas vistas (cliente y admin) contra la instancia
  local y confirmar visualmente que el mensaje del hito de asignación ahora se muestra junto al
  hito, replicando el caso reportado en la tarea #6193. Confirmado manualmente por el desarrollador.
