## 1. Base de datos

- [x] 1.1 Escribir el script de `ALTER PROCEDURE PROC_GRABAR_EVT_TICKETS` (agrega `HUBO_NOTIF_AGENDA
      SMALLINT` y `COD_USUARIO_NOTIF_AGENDA INTEGER` como parámetros de salida, poblados a partir de
      `V_COD_USUARIO_AGENDA`/`V_NOTIF_RESULTADO` ya resueltos en el bloque existente de "Evento de
      ticket agendado") en `db-scripts/agendaEventoTickets/pendientes/<nombre>.sql`, sin ejecutarlo
      contra la base. Verificar completitud leyendo el script contra el DDL actual del SP (debe
      preservar toda la lógica existente, solo agregar los dos parámetros y su asignación).
- [x] 1.2 Pedir confirmación explícita al desarrollador antes de ejecutar el script. Si se puede
      ejecutar vía `query_database`/tool equivalente, hacerlo recién tras la confirmación y mover el
      archivo a `db-scripts/agendaEventoTickets/aplicados/` con prefijo `AAAAMMDD-`; si no, esperar
      que el desarrollador confirme haberlo corrido manualmente antes de mover el archivo.

## 2. Frontend (evento JS)

- [x] 2.1 Editar `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`
      (handler de `#btnGuardarEvento`, bloque de alta exitosa ~línea 664-679): tras el bloque
      existente de `HUBO_CAMBIO_ESTADO`/`COD_CLIENTE_NOTIF`, agregar el bloque análogo para
      `HUBO_NOTIF_AGENDA === 1` que dispare
      `ControlesChat.Send("U" + resultado[0].COD_USUARIO_NOTIF_AGENDA, "", "onNotifMsjTicketRecibido_U" + resultado[0].COD_USUARIO_NOTIF_AGENDA)`
      con el mismo patrón try/catch. Verificar leyendo el diff: no debe tocarse el bloque de
      `_cod_evento_editar` (edición) ni `guardarEvento`.
- [x] 2.2 Correr `compilar_y_previsualizar` sobre `170421186-agendaEventoTickets` y verificar
      `exitoso: true` en la respuesta.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Crear/actualizar `playwright/specs/agendaEventoTickets.spec.js`: con dos contextos de
      browser logueados como usuarios distintos (A y B), A agenda un evento de ticket en la agenda
      de B y se verifica que la campana de B actualiza su badge en vivo (sin recargar) y que el
      dropdown de B muestra la fila "<nombre de A> te agendó el ticket #<cod>" con el ticket como
      link -- cubre los escenarios "Agendamiento a nombre de otro usuario dispara el aviso en vivo" y
      el requerimiento ya vigente de texto personalizado.
- [x] 3.2 Agregar un caso en el mismo spec para autoagendamiento (A agenda en su propia agenda): se
      verifica que no aparece ninguna notificación nueva en la campana de A -- cubre "Autoagendamiento
      no dispara ningún aviso en vivo".

## 4. Verificación manual

- [x] 4.1 Con el script de BD ya aplicado (ver tarea 1.2) y el JS compilado, repetir el escenario de
      agendamiento cruzado entre dos usuarios reales con sesión abierta y confirmar visualmente que
      se dispara el BSNotify de alarma (toast) en el navegador del usuario destino, sin F5 -- requiere
      confirmación explícita del desarrollador (captura o descripción de lo visto), ya que el disparo
      del toast depende del estado real de conexión SignalR, no reproducible de forma confiable en
      Playwright.
