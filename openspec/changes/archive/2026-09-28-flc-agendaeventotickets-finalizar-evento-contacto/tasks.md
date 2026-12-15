## 1. Base de datos

- [x] 1.1 Escribir el script de alta de `PROC_FINALIZAR_EVENTO` (ver `design.md` - Decisions) en
      `db-scripts/agenda_evento_tickets/pendientes/<fecha>-proc-finalizar-evento.sql`, contrato
      `RESULTADO`/`MENSAJE_ERROR`, `UPDATE EVENTOS SET REALIZADO = 1 WHERE COD_EVENTO =
      :P_COD_EVENTO`.
- [x] 1.2 Escribir el script de modificación de `PROC_GET_EVTOS_X_USUARIO` en
      `db-scripts/agenda_evento_tickets/pendientes/<fecha>-proc-get-evtos-x-usuario-realizado.sql`,
      agregando `REALIZADO SMALLINT` a `RETURNS` y al `SELECT`/`INTO` del cursor, sin tocar el resto
      de columnas ni el filtro.
- [x] 1.3 Mostrarle ambos scripts al desarrollador y esperar confirmación explícita antes de
      ejecutarlos contra la base (regla de seguridad de datos, `CLAUDE.md`).
- [x] 1.4 Tras la confirmación y ejecución (propia vía `query_database` o del desarrollador),
      mover cada script a `db-scripts/agenda_evento_tickets/aplicados/` con prefijo `AAAAMMDD-`.

## 2. Webservice `PROC_FINALIZAR_EVENTO`

- [x] 2.1 Una vez aplicado el script de la tarea 1.1, dar de alta el webservice con
      `crear_webservice_desde_procedure(nombreProcedure: "PROC_FINALIZAR_EVENTO")` y linkearlo al
      formulario `170421186-agendaEventoTickets` con `linkear_webservice_formulario`.
- [x] 2.2 Declarar `PROC_FINALIZAR_EVENTO` en
      `JK3-ADA/Forms/170421186-agendaEventoTickets/dependencias/dependencias.json`.

## 3. Modal — estructura (HTMLBOX `CONTROL_CALENDARIO_MODAL`)

- [x] 3.1 Con `modificar_control` sobre `CONTROL_CALENDARIO_MODAL`, agregar dentro de
      `#filaTicketAsociado` (o una fila hermana, junto a `#txtNroTicket`/`#txtClienteTicket`) un
      campo de solo lectura `#txtContactoTicket` con su label "Contacto".
- [x] 3.2 Con `modificar_control` sobre `CONTROL_CALENDARIO_MODAL`, agregar el botón
      `#btnFinalizarEvento` ("Finalizar evento") dentro de `#modalNuevoEvento`, oculto por defecto
      (mismo patrón que `#btnVerTicket`).
- [x] 3.3 Compilar (`compilar_y_previsualizar`) y verificar en frío, buscando `#txtContactoTicket` y
      `#btnFinalizarEvento` en `form.html`, que ambos existan con el tag/atributos esperados.

## 4. Eventos — `FORM_SCRIPTS` (`eventos/170421186-FORM_SCRIPTS.js`)

- [x] 4.1 En `pintarEventos()`, pintar `backgroundColor`/`borderColor` como `'#c8e6c9'` cuando
      `evento.REALIZADO === 1`, manteniendo `evento.COLOR || '#3788d8'` en el resto de los casos.
- [x] 4.2 En `abrirModalEditarEvento`, guardar `evento.REALIZADO` (ya viene en la respuesta de
      `PROC_GET_EVENTO_X_CODIGO`) y usarlo para mostrar/ocultar `#btnFinalizarEvento` (oculto si
      `_es_cliente` es `true`, si `REALIZADO === 1`, o si es alta nueva — ver tarea 4.4).
- [x] 4.3 En `abrirModalEditarEvento`, cuando `extendedProps.codReclamo` no es nulo, invocar
      `WebserviceJKMT.Ejecutar('PROC_GET_INFO_TICKET_PORTAL', { P_COD_RECLAMO: codReclamo }, ...)` y
      completar `#txtContactoTicket` con `resultados[0].CONTACTO` (vacío si no hay resultados);
      limpiar `#txtContactoTicket` cuando no hay ticket asociado (mismo `else` que ya limpia
      `#txtNroTicket`/`#txtClienteTicket` en `mostrarTicketAsociado`).
- [x] 4.4 En `abrirModalNuevoEvento`, ocultar `#btnFinalizarEvento` (evento nuevo, sin
      `_cod_evento_editar`).
- [x] 4.5 Agregar el handler `$('#btnFinalizarEvento').on('click', ...)` que invoca
      `WebserviceJKMT.Ejecutar('PROC_FINALIZAR_EVENTO', { P_COD_EVENTO: _cod_evento_editar },
      onExito, onError, false)`; en éxito (`RESULTADO === 1`) cierra la modal
      (`$('#modalNuevoEvento').modal('hide')`) y llama a `cargarEventos()`; en error muestra
      `BSAlert(MENSAJE_ERROR)` sin cerrar la modal.
- [x] 4.6 Compilar (`compilar_y_previsualizar`) y verificar en frío el `.js` resultante (los cambios
      de evento ya existente no requieren recompilar el HTML, pero sí confirmar que no quedó
      código roto en `form.html`/`form.json` tras la tanda de cambios de la sección 3).

## 5. Testing automatizado (Playwright)

- [x] 5.1 En `playwright/specs/agendaEventoTickets.spec.js`, agregar un caso: coordinador abre un
      evento existente no finalizado, hace click en "Finalizar evento", y el evento pasa a pintarse
      con fondo verde claro (`#c8e6c9`) al recargar el calendario.
- [x] 5.2 Agregar un caso: al reabrir un evento ya finalizado, `#btnFinalizarEvento` no está visible.
- [x] 5.3 Agregar un caso: al abrir un evento con ticket asociado, `#txtContactoTicket` muestra el
      contacto esperado del ticket.

## 6. Verificación manual

- [x] 6.1 Con Claude in Chrome (o manualmente), confirmar contra la instancia real: click en
      "Finalizar evento" persiste `REALIZADO = 1` en BD, el color cambia en el calendario sin
      recargar la página completa, y `#btnFinalizarEvento` no vuelve a aparecer en ese evento.
      Reportar con captura o descripción explícita de lo visto.
