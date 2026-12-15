## 1. detalleTicket

- [x] 1.1 En `eventos/170421168-FORM_SCRIPTS.js`, agregar la función
  `formatearFechaConAnioSiCorresponde(fecha)` (envuelve `formatearFechaCompleta(fecha)` e
  inserta el año solo si `new Date(fecha).getFullYear()` difiere de `new Date().getFullYear()`;
  `formatearFechaCompleta` devuelve fecha+hora combinadas con separador `" · "`, así que el año se
  inserta antes de ese separador, no al final del string) y reemplazar las dos invocaciones
  directas a `formatearFechaCompleta` dentro de `cargarInformacionAgenda` por esta función.
  Verificado editando directamente el `.js` (evento ya existente, no requiere `crear_evento_*`).
- [x] 1.2 Ejecutado `compilar_y_previsualizar` para `detalleTicket` (`exitoso: true`). `form.html`
  no sirve para verificar el JS del evento `FORM_SCRIPTS` (no se inlinea en el HTML compilado,
  solo queda como metadata en `form.json`); verificación real confirmada por el desarrollador
  probando el formulario en vivo (resultado correcto: "mié 24 oct 2018 · 15:00 / 16:00").

## 2. detalleTicketInterno

- [x] 2.1 En `eventos/170421176-FORM_SCRIPTS.js`, agregada la misma función
  `formatearFechaConAnioSiCorresponde(fecha)` (misma corrección de inserción antes del separador
  `" · "`) y reemplazadas las dos invocaciones directas a `formatearFechaCompleta` dentro de
  `cargarInformacionAgenda` por esta función, sin alterar el avatar de iniciales ni la clase
  `text-danger` de vencido.
- [x] 2.2 Ejecutado `compilar_y_previsualizar` para `detalleTicketInterno` (`exitoso: true`).
  Verificación por `form.html` no aplicable (ver nota en 1.2); verificar en vivo junto con el
  resto en 5.1.

## 3. misTareas

- [x] 3.1 En `eventos/170421183-FORM_SCRIPTS.js`, agregada la misma función
  `formatearFechaConAnioSiCorresponde(fecha)` (misma corrección de inserción antes del separador
  `" · "`) y reemplazadas las dos invocaciones directas a `formatearFechaCompleta` dentro de
  `cargarInformacionAgenda` por esta función, sin alterar el contador `#agenda-contador` ni el
  estado vacío del panel.
- [x] 3.2 Ejecutado `compilar_y_previsualizar` para `misTareas` (`exitoso: true`). Verificación
  por `form.html` no aplicable (ver nota en 1.2); verificar en vivo junto con el resto en 5.1.

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/detalleTicket.spec.js`, agregado `test.describe` con un caso que
  abre el panel "Agenda / planificación" con una agenda de año distinto al actual y verifica que
  el texto de fecha mostrado incluye el año, y otro caso con una agenda del año actual que
  verifica que el texto NO incluye el año (reusa el helper `filaAgenda` ya existente). Al correrlos
  se detectó que `playwright/local/CREAR.json` tenía mal configurado el login de
  `170421168-detalleTicket` (login único `USUARIOPRO`/`123`, sin `loginPath` — causaba una
  redirección a `agendaEventoTickets` también en los tests de agenda YA existentes, no solo en los
  nuevos); se corrigió a doble login `PRUEBASTICKET`/`1` + `loginPath: /abm/loginAtencionTickets`
  (mismo patrón que `misTickets`/`emisionreclamo`). Con la corrección, los 2 tests nuevos y los 3
  tests de agenda preexistentes de este spec pasan (`5/5 passed`).
- [x] 4.2 En `playwright/specs/detalleTicketInterno.spec.js`, agregados los mismos dos casos
  (agenda de año distinto al actual con año visible / agenda del año actual sin año), reusando el
  `filaAgenda` ya existente en este spec (`2/2 passed`).
- [x] 4.3 En `playwright/specs/misTareas.spec.js`, agregados los mismos dos casos para el panel de
  agenda de la tarea, dentro del `test.describe` existente de "panel de detalle de tarea",
  reusando `mockearPanelesDetalleTarea`/`abrirDetalleTareaFixture` (`2/2 passed`).

## 5. Verificación manual

- [x] 5.1 Confirmado por el desarrollador en vivo: los tres paneles (`detalleTicket`,
  `detalleTicketInterno`, `misTareas`) muestran el año de forma correcta y consistente con una
  agenda de año distinto al actual (ej. "mié 24 oct 2018 · 15:00 / 16:00" en `detalleTicket`).
