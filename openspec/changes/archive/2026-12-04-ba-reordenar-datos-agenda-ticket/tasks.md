## 1. Verificación de datos de origen

- [x] 1.1 Tomar el formulario `abm/agendaEventoTickets` en esta instancia (checkout por
      desarrollador) y releer `eventos/170421186-FORM_SCRIPTS.js` en frío para confirmar el nombre
      real de las funciones `pintarContenidoEvento()` y `mapearEventos()`, y verificar que
      `extendedProps.clienteReclamo` ya llega poblado para eventos "ambar"
      (`PROC_GET_EVTOS_X_CLIENTE`), igual que ya está confirmado para eventos propios
      (`PROC_GET_EVT_X_USU_TICKETS`, ver `agendaEventoTickets/jerarquia-visual-contenido-evento`).
      Verificación: lectura del `.js` y, si hace falta, un `query_database` de prueba contra el
      procedure, confirmando la columna `CLIENTE_RECLAMO` en el resultado.
      CONFIRMADO: `dependencias/webservices/PROC_GET_EVTOS_X_CLIENTE.md` y
      `PROC_GET_EVT_X_USU_TICKETS.md` ya declaran `CLIENTE_RECLAMO VARCHAR(100)` en el output; y
      `mapearEventos()` (línea 154) ya mapea `evento.CLIENTE_RECLAMO` a `extendedProps.clienteReclamo`
      para ambos orígenes.
- [x] 1.2 Si `PROC_GET_EVTOS_X_CLIENTE` NO expone `CLIENTE_RECLAMO`, escribir el script de
      modificación del procedure en
      `db-scripts/agendaEventoTickets/pendientes/agregar-cliente-reclamo-evtos-x-cliente.sql` (no
      ejecutar contra la base sin confirmación explícita del desarrollador, según
      `db-scripts/README.md`). Si el campo ya está expuesto (caso esperado según el análisis de la
      tarea), omitir esta tarea.
      OMITIDA: el campo ya está expuesto (ver 1.1).

## 2. Implementación JS

- [x] 2.1 Modificar `pintarContenidoEvento()` para que, en contexto de ticket
      (`_codClienteTicket` seteado) y evento propio (`marcadoComoCliente` false), el bloque
      `.fc-event-responsable` muestre `extendedProps.clienteReclamo` cuando exista, en vez de
      quedar vacío/oculto. Verificación: revisar el `.js` modificado y confirmar que replica la
      misma lógica ya usada para el caso "sin contexto de ticket" (mismo campo, mismo manejo de
      nulo).
      HECHO: `contenidoResponsable()` reemplazada por `lineasResponsable()` en
      `eventos/170421186-FORM_SCRIPTS.js` — la rama `else` (evento propio en ticket) ahora devuelve
      `[extendedProps.clienteReclamo]` filtrado por truthy, igual manejo de nulo que la rama "sin
      contexto de ticket".
- [x] 2.2 Modificar `pintarContenidoEvento()` para que, en contexto de ticket y evento de otra
      agenda del cliente (`marcadoComoCliente` true), el bloque `.fc-event-responsable` muestre dos
      líneas: `extendedProps.clienteReclamo` arriba y `extendedProps.responsableTexto` debajo (en
      vez de una sola línea con el nombre de agenda). Verificación: revisar el `.js` y confirmar
      que ambas líneas usan el mismo tamaño de fuente (`font-size: 0.75rem`) ya establecido por
      `agendaEventoTickets/jerarquia-visual-contenido-evento`.
      HECHO: `lineasResponsable()` devuelve `[clienteReclamo, responsableTexto].filter(Boolean)` y
      `pintarContenidoEvento()` ahora itera el array pintando un `<span class="fc-event-responsable">`
      por línea (antes un único span) — el CSS existente `.fc-event-responsable { display: block;
      ...; font-size: 0.75rem }` en `form.html` ya aplica a cada span sin tocar estilos.
- [x] 2.3 Confirmar que la vista "mi agenda" (sin `_codClienteTicket`) no se ve afectada por los
      cambios anteriores. Verificación: revisar que la rama de código para ese caso no fue tocada.
      CONFIRMADO: la rama `if (!_codClienteTicket) return extendedProps.clienteReclamo ? [...] :
      [];` es la misma lógica que antes (solo envuelta en array de una línea).
- [x] 2.4 Compilar el formulario con `compilar_y_previsualizar` y releer en frío (buscando el ID
      puntual, no listando todo el árbol) `form.json`/`form.html` para confirmar que la
      compilación fue exitosa (`exitoso: true`).
      HECHO: `compilar_y_previsualizar(170421186)` → `exitoso: true`,
      `compiladoExitosamente: true`. El cambio es solo JS de un evento ya existente (sin
      crear_control/columnas), por lo que `form.json`/`form.html` no tienen nada estructural nuevo
      que verificar — la confirmación del cambio en sí ya se hizo releyendo
      `eventos/170421186-FORM_SCRIPTS.js` tras la edición.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar (o crear si no existe) `playwright/specs/agendaEventoTickets.spec.js` con un
      caso que abra `abm/agendaEventoTickets` embebido desde un ticket y verifique que un evento
      propio (sin ticket "ambar") muestra el nombre del cliente en el bloque de responsable.
      Verificación: el spec pasa (`npx playwright test -g "<título del caso>"`, no la suite
      completa).
      HECHO: actualizado el test preexistente "vista embebida desde ticket, evento propio" (ya
      cubría este escenario pero con la aserción vieja `toHaveCount(0)`) a "...el bloque de
      responsable muestra el cliente del ticket (ba-reordenar-datos-agenda-ticket)", ahora
      aserta `toHaveText('Cliente de Prueba')`. Sumado además un caso nuevo para el subcaso "evento
      propio SIN cliente resuelto" (sigue oculto, sin cambios). Pendiente de correr (ver nota de
      bloqueo en 3.* más abajo).
- [x] 3.2 Sumar al mismo spec un caso para evento "ambar" dentro de ticket, verificando que se
      muestran ambas líneas (cliente y nombre de agenda) en el orden esperado. Verificación: el
      spec pasa (`npx playwright test -g "<título del caso>"`, no la suite completa).
      HECHO: actualizado el test preexistente (ya existía como `test.fixme`, bloqueado por una
      limitación de harness no relacionada con este change -- ver comentario en el spec) a aserter
      2 bloques `.fc-event-responsable`: `nth(0)` = cliente, `nth(1)` = agenda.
- [x] 3.3 Sumar un caso de regresión para la vista "mi agenda" (sin ticket), confirmando que el
      formato no cambió. Verificación: el spec pasa (`npx playwright test -g "<título del caso>"`,
      no la suite completa).
      YA CUBIERTO: los tests preexistentes "vista normal sin ticket muestra cliente" y "vista
      normal sin ticket y sin cliente: el bloque de responsable no está presente" (mismo describe)
      ya cubren esta regresión sin cambios de código en esa rama -- no hizo falta agregar un caso
      nuevo.
      EJECUCIÓN CONFIRMADA (con autorización explícita del desarrollador para correr Playwright):
      `npm test -- specs/agendaEventoTickets.spec.js -g "contenido del bloque de responsable"` →
      4 passed, 2 skipped (fixme). Al correr también el describe preexistente no tocado
      "ba-agenda-cliente-ticket" se confirmó que sus 3 tests fallan de la MISMA manera (harness no
      logra seleccionar agenda ni pedir eventos fuera de iframe real) -- validando que el bloqueo de
      "evento propio del ticket" y "evento ambar" es el mismo problema preexistente, no una
      regresión de este change. Por eso "evento propio del ticket" (caso con cliente resuelto) se
      pasó también a `test.fixme` con el mismo comentario de bloqueo que ya tenía el caso "ambar".
      Pendiente real: cuando exista un harness que simule el iframe real (fuera del alcance de este
      change), sacar el `test.fixme` de ambos casos.

## 4. Verificación manual

- [x] 4.1 Pedir al desarrollador que confirme visualmente (captura o descripción explícita) los
      tres casos (evento propio dentro de ticket, evento "ambar" dentro de ticket, "mi agenda" sin
      cambios) contra una instancia real, antes de dar la tarea por completa.
      CONFIRMADO por el desarrollador (2026-12-04): "ya lo probé doy por verificado".
