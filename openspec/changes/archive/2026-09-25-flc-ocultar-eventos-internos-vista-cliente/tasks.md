## 1. Base de datos

- [x] 1.1 Escribir el script en
      `db-scripts/agenda_evento_tickets/pendientes/modificar-proc-get-evtos-x-usu-cliente-excluir-internos.sql`
      con `CREATE OR ALTER PROCEDURE PROC_GET_EVTOS_X_USU_CLIENTE` agregando al `WHERE` existente la
      condición `(EV.INTERNO = 0 OR EV.INTERNO IS NULL)`, sin tocar parámetros de entrada ni columnas
      de salida.
- [x] 1.2 Pedir confirmación explícita del desarrollador antes de ejecutar el script. Si se puede
      ejecutar vía `query_database`, correrlo tras la confirmación y mover el archivo a
      `db-scripts/agenda_evento_tickets/aplicados/` con prefijo de fecha (`AAAAMMDD-nombre.sql`). Si
      no, pedirle al desarrollador que lo corra manualmente y mover el archivo a `aplicados/` recién
      cuando confirme que lo aplicó.

## 2. Verificación

- [x] 2.1 Con el script aplicado, confirmar con `query_database` (SELECT de solo lectura) que
      `PROC_GET_EVTOS_X_USU_CLIENTE` ya no devuelve eventos con `EVENTOS.INTERNO = 1` para un
      `P_COD_USUARIO` de prueba que tenga al menos un evento interno y uno no interno en el rango de
      fechas consultado.

## 3. Testing automatizado (Playwright)

- [ ] 3.1 En `playwright/specs/agendaEventoTickets.spec.js`, agregar un caso que: (a) como
      coordinador, cree un evento asociado a un ticket con la opción "interno" marcada y otro sin
      marcar; (b) loguee como el usuario cliente de ese ticket y verifique que el calendario de la
      vista de cliente solo pinta el evento no interno, nunca el interno.
