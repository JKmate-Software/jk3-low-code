## 1. Investigación previa (obligatoria antes de tocar código)

- [x] 1.1 Inspeccionar `abm/agendaEventoTickets` (`JK3-ADA/Forms/170421186-agendaEventoTickets`) con
      `obtener_estado_formulario` para ver los controles/eventos reales del calendario y de la modal
      de evento. El checkout ya tiene tomados `FORM_ONLOAD`, `FORM_SCRIPTS` y
      `GRIDAGENDAS_SELECCIONFILA`; si el código que pinta el calendario o arma la modal vive en otro
      evento no tomado todavía, tomarlo primero.
      - Confirmado: `pintarEventos()` (dentro de `170421186-FORM_SCRIPTS.js`) pinta el calendario;
        `abrirModalNuevoEvento`/`abrirModalEditarEvento` (mismo archivo) arman la modal
        (`#modalNuevoEvento`, HTML declarado en el HTMLBOX `CONTROL_CALENDARIO_MODAL`). No hizo falta
        tomar ningún evento adicional.
- [x] 1.2 Confirmar, revisando el código real ya tomado del formulario (paso 1.1), que
      `PROC_GET_EVTOS_X_USU_CLIENTE` (vista cliente) y `PROC_GET_EVTOS_X_USUARIO` (vista
      coordinación — compartido con `abm/agendaEvento`, confirmado con `JKMT_DONDE_SE_USA`) son
      efectivamente los SPs que alimentan el calendario en cada vista.
      - Confirmado en `cargarEventos()`: rama `_es_cliente` llama a `PROC_GET_EVTOS_X_USU_CLIENTE`,
        rama coordinación llama a `PROC_GET_EVTOS_X_USUARIO`. Ambas ramas terminan en `pintarEventos`.
- [x] 1.3 Identificar la convención ya usada en el ERP para navegar al detalle de un `RECLAMOS` desde
      otra pantalla (querystring a un formulario, browser o reporte), para reutilizarla en el botón
      "Ver ticket" en vez de inventar una nueva (ver design.md - Open Questions).
      - Confirmado por el desarrollador: `window.location.href = '/abm/detalleTicketInterno?nroTicket=' + codReclamo`.

## 2. Base de datos

- [x] 2.1 Escribir en `db-scripts/agenda_evento_tickets/pendientes/<nombre>.sql` el script que agrega
      a `PROC_GET_EVTOS_X_USU_CLIENTE` y a `PROC_GET_EVTOS_X_USUARIO` las columnas de salida
      `COD_RECLAMO` y los datos de cliente del ticket (resueltos vía `RECLAMOS`) — sin tocar
      parámetros ni columnas de salida existentes de ninguno de los dos (`PROC_GET_EVTOS_X_USUARIO`
      lo sigue usando `abm/agendaEvento` sin lógica de tickets). No ejecutar contra la base: esperar
      confirmación explícita del desarrollador (regla de seguridad de datos del repo) y recién ahí,
      si el agente puede ejecutarlo, correrlo y mover el archivo a `aplicados/` con prefijo
      `AAAAMMDD-`.
      - Columnas agregadas: `COD_RECLAMO INTEGER`, `CLIENTE_RECLAMO VARCHAR(100)` (vía `LEFT JOIN
        RECLAMOS`/`CLIENTES`). El desarrollador confirmó y aplicó el script manualmente; movido a
        `db-scripts/agenda_evento_tickets/aplicados/20260928-agregar-cod-reclamo-cliente-evtos-calendario.sql`.
        Confirmado también que `PROC_GET_EVENTO_X_CODIGO` (el SP que alimenta la modal al editar) NO
        se modifica — está fuera del alcance de este change (ver sección 4, se resuelve con
        `extendedProps` del propio evento de FullCalendar).

## 3. Calendario: prefijo de ticket

- [x] 3.1 En el JS que pinta cada evento del calendario (identificado en 1.1), anteponer el número de
      ticket al título/texto del evento cuando `COD_RECLAMO` no sea nulo, sin modificar el texto de
      los eventos sin ticket asociado.
      - Implementado en `pintarEventos()`: `'#' + COD_RECLAMO + ' - ' + textoEvento` (mismo formato
        que ya usa `asuntoTicket`), o el texto original sin prefijo si `COD_RECLAMO` es nulo. También
        se agregan `codReclamo`/`clienteReclamo` como `extendedProps` de cada evento de FullCalendar,
        para reutilizarlos en la modal sin otra llamada a webservice (ver 4.1).
- [x] 3.2 Aplicar el mismo comportamiento en ambas vistas (coordinación y cliente).
      - `pintarEventos()` es la única función que pinta el calendario en ambas ramas (`_es_cliente`
        true/false de `cargarEventos()`), así que el cambio aplica a ambas vistas automáticamente.

## 4. Modal de evento: campos de ticket y botón de detalle

- [x] 4.1 Agregar a la modal (`crear_control`/`modificar_control` o edición del JS que arma la modal,
      según lo que muestre 1.1) los 2 campos de solo lectura: número de ticket y cliente del ticket.
      - Agregados `#txtNroTicket`/`#txtClienteTicket` (readonly) vía `modificar_control` sobre el
        HTMLBOX `CONTROL_CALENDARIO_MODAL` (170422553), envueltos en `#filaTicketAsociado`. Se
        alimentan de `extendedProps` del evento clickeado (no de `PROC_GET_EVENTO_X_CODIGO`, que queda
        fuera de alcance — ver nota en 2.1).
- [x] 4.2 Mostrar/ocultar esos 2 campos según `COD_RECLAMO` sea o no nulo, en ambas vistas
      (coordinación y cliente).
      - Función `mostrarTicketAsociado(codReclamo, clienteReclamo)`: muestra/oculta
        `#filaTicketAsociado` según corresponda; se llama con `null` en `abrirModalNuevoEvento`
        (alta, sin evento persistido todavía) y con los `extendedProps` reales en
        `abrirModalEditarEvento`. No distingue vista cliente/coordinación para estos 2 campos, tal
        como pide la spec.
- [x] 4.3 Agregar el botón "Ver ticket" en la modal, visible solo cuando `DE_CREAR = 1`
      (coordinación) y el evento tiene `COD_RECLAMO`; oculto en la vista cliente.
      - Mismo `mostrarTicketAsociado`: `$('#btnVerTicket').toggle(!_es_cliente)` solo cuando hay
        `codReclamo`; permanece oculto si no hay ticket o si `_es_cliente` es true.
- [x] 4.4 Implementar el `onClick` del botón reutilizando la convención de navegación identificada en
      1.3.
      - `window.location.href = '/abm/detalleTicketInterno?nroTicket=' + codReclamo` (confirmado por
        el desarrollador en 1.3), usando el `codReclamo` guardado en `$('#btnVerTicket').data(...)`.

## 5. Compilación y verificación

- [x] 5.1 Llamar a `compilar_y_previsualizar` y esperar `exitoso: true` tras completar los cambios de
      estructura (controles/eventos) de las secciones 3 y 4.
      - `compilar_y_previsualizar(170421186)` → `exitoso: true`, `compiladoExitosamente: true`.
- [x] 5.2 Releer en frío `form.json`/`form.html` (buscar los IDs puntuales agregados) para confirmar
      que los controles nuevos y sus propiedades quedaron como se esperaba.
      - Confirmado en `form.html`: `#filaTicketAsociado`, `#txtNroTicket`, `#txtClienteTicket` y
        `#btnVerTicket` (`display:none` por defecto, como se pidió) presentes con el markup esperado.
        El código de `FORM_SCRIPTS` no se embebe en `form.html` (los eventos de esta plantilla se
        sirven desde su propio código persistido, no inline) — verificado en cambio releyendo
        `eventos/170421186-FORM_SCRIPTS.js` tras el guardado.

## 6. Testing

### Testing automatizado (Playwright)
- [ ] 6.1 En `playwright/specs/agendaEventoTickets.spec.js`, agregar un caso que cree/edite un evento
      con `COD_RECLAMO` y verifique que el calendario muestra el título con el prefijo de ticket.
- [ ] 6.2 Agregar un caso que abra la modal de un evento con ticket asociado en vista coordinación y
      verifique que se muestran número de ticket, cliente y el botón "Ver ticket".
- [ ] 6.3 Agregar un caso que abra la modal de un evento con ticket asociado en vista cliente y
      verifique que se muestran número de ticket y cliente, pero SIN el botón "Ver ticket".
- [ ] 6.4 Agregar un caso que abra la modal de un evento sin `COD_RECLAMO` y verifique que no se
      muestra ninguno de los 2 campos ni el botón.

### Verificación manual
- [x] 6.5 Click en el botón "Ver ticket" contra una instancia real y confirmar que abre el detalle
      del reclamo correcto (requiere confirmación del desarrollador, preferentemente con captura).
      - Confirmado por el desarrollador: "ya lo verifiqué y queda correctamente".
