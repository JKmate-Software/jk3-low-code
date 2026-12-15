## 1. misTickets (170421172)

- [x] 1.1 Editar directamente `JK3-ADA/Forms/170421172-misTickets/eventos/170421172-FORM_SCRIPTS.js`
  (evento ya existente, no requiere `crear_evento_*`): en `cargarTickets()`, donde se arma
  `el.COD_RECLAMO`, agregar `onclick="verTicket(<codReclamo>)"` y `onmousedown` con
  `abrirTicketNuevaPestana(event, <codReclamo>)` (mismos handlers que ya usa el botón de acciones de
  la fila) y estilo `cursor: pointer`. Verificar leyendo el archivo editado que el `<span>` de
  `el.COD_RECLAMO` quedó con ambos handlers y el estilo de cursor.
- [x] 1.2 Correr `compilar_y_previsualizar` para el formulario misTickets (170421172), esperar
  `exitoso: true`, y verificar en frío (lectura fresca, no releer memoria previa) el `form.html`
  buscando el `COD_RECLAMO` puntual para confirmar que el handler quedó compilado.

## 2. misTicketsInterno (170421179)

- [x] 2.1 Editar directamente
  `JK3-ADA/Forms/170421179-misTicketsInterno/eventos/170421179-FORM_SCRIPTS.js` (evento ya
  existente): en la función equivalente a `cargarTickets()` (línea ~818), donde se arma
  `el.COD_RECLAMO`, agregar `onclick="verTicket(<codReclamo>)"` y `onmousedown` con
  `abrirTicketNuevaPestana(event, <codReclamo>)` (mismos handlers que ya usa el botón de acciones de
  la fila) y estilo `cursor: pointer`. Verificar leyendo el archivo editado que el `<span>` de
  `el.COD_RECLAMO` quedó con ambos handlers y el estilo de cursor.
- [x] 2.2 Correr `compilar_y_previsualizar` para el formulario misTicketsInterno (170421179),
  esperar `exitoso: true`, y verificar en frío el `form.html` buscando el `COD_RECLAMO` puntual
  para confirmar que el handler quedó compilado.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar/crear `playwright/specs/misTickets.spec.js` con un caso que haga click en el
  número de ticket de la primera fila de la grilla y verifique que navega a
  `/abm/detalleTicket?nroTicket=<codReclamo>` (mismo destino que el botón de acciones).
- [x] 3.2 Actualizar/crear `playwright/specs/misTicketsInterno.spec.js` con un caso equivalente que
  verifique navegación a `/abm/detalleTicketInterno?nroTicket=<codReclamo>` al clickear el número de
  ticket.
- [x] 3.3 En ambos specs, agregar una aserción de que el elemento del número de ticket tiene
  `cursor: pointer` (vía estilo computado).
