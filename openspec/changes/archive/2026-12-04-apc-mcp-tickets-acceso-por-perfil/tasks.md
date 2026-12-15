# Tasks

## 1. Producción: parche manual de 4.1 y 4.10 (lo corre el desarrollador)

- [x] 1.1 Guardar los rollbacks de producción. Ya están extraídos en
  `produccion/rollback/01-proc-get-tickets-admin-portal-rollback.sql` y
  `produccion/rollback/02-get-asignacion-desarrolladores-rollback.sql`. Antes de correr, verificar
  que el fuente actual de producción no cambió desde el 2026-12-03 (comparar `CHAR_LENGTH` de
  `RDB$PROCEDURE_SOURCE`).
- [x] 1.2 El desarrollador corre `produccion/01-proc-get-tickets-admin-portal.sql` y
  `produccion/02-get-asignacion-desarrolladores.sql` en `crear-prod`. Verificar en solo lectura con
  `firebird-clientes`: los dos SPs dependen de `FN_MCP_ACCESO_CLIENTE` /
  `PROC_VALIDA_ACCESO_MCP` en `RDB$DEPENDENCIES`.

## 2. DESARROLLO: objetos nuevos

- [x] 2.1 Aplicar `db-scripts/MCPTickets/pendientes/01-excepcion-exc-mcp-sin-acceso.sql`. Verificar
  que `RDB$EXCEPTIONS` tenga `EXC_MCP_SIN_ACCESO`.
- [x] 2.2 Aplicar `db-scripts/MCPTickets/pendientes/02-tabla-mcp-usuarios-clientes.sql`. Verificar
  la tabla, su PK y sus dos FK con `get_constraints`.
- [x] 2.3 Aplicar `db-scripts/MCPTickets/pendientes/03-funciones-fn-mcp.sql`. Verificar que existan
  las 7 `FN_MCP_*` en `RDB$FUNCTIONS` y que `SELECT FN_MCP_PERFIL() FROM RDB$DATABASE` sin contexto
  devuelva 0.
- [x] 2.4 Aplicar `db-scripts/MCPTickets/pendientes/04-proc-valida-acceso-mcp.sql`. Verificar que
  exista en `RDB$PROCEDURES`.
- [x] 2.5 Cargar `db-scripts/MCPTickets/datos-prueba/mcp-usuarios-clientes.sql`. Verificar las 3
  filas y `DE_CREAR = 1` en 11116111 y 11164111.

## 3. DESARROLLO: bloque MCP en los SPs existentes

Cada script es el DDL actual de DESARROLLO más el bloque de su sección. Su respaldo está en
`db-scripts/MCPTickets/rollback/` con el mismo prefijo y sufijo `-rollback`. Antes del ok de
`jkmate-apply`, revisar el diff de cada script contra su rollback: tiene que mostrar solo líneas
`-- PROVISORIO MCP`, y no quedar ninguna marca `-- REVISAR` sin resolver.

- [x] 3.1 `pendientes/06-sp-proc-get-tickets-admin-portal.sql` (4.1).
- [x] 3.2 `pendientes/07-sp-proc-get-hitos-ticket-portal.sql` (4.2).
- [x] 3.3 `pendientes/08-sp-proc-get-pres-ticket-portal.sql` (4.3).
- [x] 3.4 `pendientes/09-sp-proc-get-info-ticket-portal.sql` (4.4).
- [x] 3.5 `pendientes/10-sp-proc-ins-men-ticket-portal.sql` (4.5).
- [x] 3.6 `pendientes/11-sp-proc-get-agendas-ticket-admin.sql` (4.6).
- [x] 3.7 `pendientes/12-sp-proc-grabar-evento.sql` (4.7).
- [x] 3.8 `pendientes/13-sp-proc-get-evtos-x-usuario.sql` (4.8).
- [x] 3.9 `pendientes/14-sp-proc-check-disponib-agendas.sql` (4.8).
- [x] 3.10 `pendientes/15-sp-proc-insert-mensaje-reclamo-jk3.sql` (4.9).
- [x] 3.11 `pendientes/16-sp-get-asignacion-desarrolladores.sql` (4.10).
- [x] 3.12 `pendientes/17-sp-proc-get-mensajes-asignacion.sql` (4.11).
- [x] 3.13 `pendientes/18-sp-proc-insert-mensajes-asignacion.sql` (4.12).
- [x] 3.14 `pendientes/19-sp-udp-asignacion-jk3.sql` (4.13).
- [x] 3.15 `pendientes/20-sp-set-orden-kanban-asignacion.sql` (4.14).
- [x] 3.16 `pendientes/21-sp-set-asignacion-jk3.sql` (4.15).
- [x] 3.17 `pendientes/22-sp-proc-get-clientes-x-nombre.sql` (4.16).
- [x] 3.18 `pendientes/23-sp-get-asignacion.sql` (`TAREAS_RESPONSABLE`, como en producción).
- [x] 3.19 Verificar los 18 SPs aplicados de una sola vez: los 18 aparecen en `RDB$DEPENDENCIES`
  dependiendo de algún objeto MCP (misma consulta que se usó en producción).

## 4. Verificación de comportamiento en DESARROLLO

Cada prueba es un `EXECUTE BLOCK` que hace `RDB$SET_CONTEXT('USER_SESSION', 'COD_USUARIO', <usuario>)`
y llama al SP en la misma conexión. Como se trata de pruebas, se corren con `firebird-desarrollo`
sin el parámetro `change`.

- [x] 4.1 Perfil 0, sin contexto: `PROC_GET_TICKETS_ADMIN_PORTAL`, `PROC_GET_INFO_TICKET_PORTAL` y
  `GET_ASIGNACION_DESARROLLADORES` devuelven lo mismo que antes del change (comparar la cantidad de
  filas con una muestra tomada antes de aplicar el grupo 3).
- [x] 4.2 Perfil 1 (11116111, DEV-PGAONA): correr los escenarios de la spec
  `mcp_tickets/acceso-usuarios-externos`:
  - listado de tickets: solo 501777;
  - detalle e historial de un ticket ajeno: error;
  - tareas propias y de 11164111: OK; de 100936: error;
  - comentar una tarea de un compañero: OK; editarla o moverla: error;
  - `PROC_GET_CLIENTES_X_NOMBRE`: solo 501777.

  Registrar el resultado de cada uno.
- [x] 4.3 Perfil 2 (15232, MIREYATEPIC):
  - listado: solo 502194;
  - historial sin mensajes internos;
  - mensaje con `P_ES_INTERNO = 1`: se graba como no interno;
  - presupuestos, agendas y tareas: error.

  Revertir los datos que hayan grabado las pruebas de escritura.

## 5. Testing automatizado (Playwright)

- [ ] 5.1 Smoke de regresión de los formularios que consumen los SPs, ya listados en
  `playwright/formularios.json`: `dashboardTicketsCliente`, `dashboardTicketsInterno`,
  `misTicketsInterno`, `misTareas`, `detalleTicket`, `detalleTicketInterno`, `agendaEvento`,
  `agendaEventoTickets`, `emisionreclamo`, `ingreso_reclamo`, `Mensajes_Asignacion`,
  `panel_desarrolladores`, `control_horarios_desarrolladores`.
  - Comando: `npm test -- -g "<formulario>"`.
  - No hace falta escribir un spec nuevo: lo cubre el smoke genérico.
  - Verifica solo que JK3 (perfil 0) sigue funcionando.

## Workflow follow-up

- Al archivar (`jkmate-archive`), los DDL de este change pueden subirse al repositorio central, pero
  **no se aplican en producción** desde ClienteFlutterMigraciones (ver `design.md`, Decisión 6).
- Change futuro: bug de `PROC_INSERT_MENSAJE_RECLAMO_JK3`, que pisa `COD_PROPUESTA` y
  `COD_SERVICIO_SEPELIO` en los seguimientos.
- Eliminar `workspace/provisorio-acceso-clientes-mcp.sql` cuando este change esté archivado: su
  contenido queda en `db-scripts/MCPTickets/aplicados/`.
