## Context

`abm/agendaEventoTickets` renderiza el calendario con FullCalendar v4 en `iniciarAgendaEventoTickets()`
(`eventos/170421186-FORM_SCRIPTS.js`). `pintarEventos()` mapea cada fila de
`PROC_GET_EVTOS_X_USUARIO` (vista de coordinación) o `PROC_GET_EVTOS_X_USU_CLIENTE` (vista cliente) a
un evento de FullCalendar, usando `evento.COLOR` (columna `AGENDA_EVENTOS.COLORWEB`) para
`backgroundColor`/`borderColor`. La modal `#modalNuevoEvento` es HTML estático dentro del control
`CONTROL_CALENDARIO_MODAL` (HTMLBOX) — sus campos (`#txtNroTicket`, `#txtClienteTicket`, etc.) no son
controles JK3 individuales, se manipulan directo con jQuery desde `FORM_SCRIPTS`.

La tabla `EVENTOS` ya tiene el flag `REALIZADO SMALLINT` (0/1) — lo graba `PROC_GRABAR_EVENTO` al
crear, y `PROC_GET_EVENTO_X_CODIGO` ya lo devuelve (se usa para la modal individual, vía
`abrirModalEditarEvento`). Lo que falta es: (a) un SP que lo actualice de forma acotada, (b) que
`PROC_GET_EVTOS_X_USUARIO` (el que arma la lista del calendario) lo devuelva, y (c) el dato de
contacto del ticket, que `PROC_GET_INFO_TICKET_PORTAL` ya expone (`CONTACTO`) pero que hoy solo se
consulta una vez al cargar el formulario (para el asunto del ticket), no por evento.

## Goals / Non-Goals

**Goals:**
- Marcar un evento como finalizado sin reenviar ni tocar el resto de sus campos ni sus sub-eventos/
  asistentes.
- Mostrar el estado finalizado solo en la vista de coordinación (donde vive el problema de "lugar
  liberado que no se ve").
- Reusar `PROC_GET_INFO_TICKET_PORTAL`, ya linkeado, para el dato de contacto — sin agregar un
  webservice nuevo para eso.

**Non-Goals:**
- No se toca la lógica de liberación/reserva de agenda (`PROC_CHECK_DISPONIB_AGENDAS` y similares) —
  el evento finalizado sigue existiendo en `EVENTOS`, solo cambia el flag y su color en el calendario.
- No se agrega el indicador de "finalizado" a la vista cliente (`PROC_GET_EVTOS_X_USU_CLIENTE`) ni a
  `abm/agendaEvento` (formulario hermano que comparte `PROC_GET_EVTOS_X_USUARIO`) — fuera del alcance
  de la tarea.
- No se resuelve "des-finalizar" un evento — la tarea no lo pide y no hay criterio de aceptación para
  revertir.

## Decisions

### Nuevo `PROC_FINALIZAR_EVENTO` en lugar de reusar `PROC_MODIFICAR_EVENTO`
`PROC_MODIFICAR_EVENTO` ya actualiza `EVENTOS.REALIZADO`, pero como parte de un `UPDATE` de **todos**
los campos del evento (requiere reenviar el registro completo) y, antes de actualizar, hace:
```sql
DELETE FROM EVENTOS_USUARIOS WHERE COD_EVENTO = :COD_EVENTO OR COD_EVENTO IN (SELECT ... WHERE
  COD_EVENTO_PRINCIPAL = :COD_EVENTO);
DELETE FROM EVENTOS WHERE COD_EVENTO_PRINCIPAL = :COD_EVENTO;
```
Es decir, borra los asistentes y los sub-eventos del evento antes de reinsertarlos — pensado para el
flujo de "guardar edición completa" (que recrea asistentes desde la modal), no para un toggle aislado.
Usarlo para "Finalizar evento" implicaría, como mínimo, resolver primero todos los campos actuales del
evento y sus asistentes para no perderlos — riesgo y complejidad innecesarios para marcar un flag.

Alternativa elegida: un SP nuevo, acotado a un solo `UPDATE`:
```sql
CREATE OR ALTER PROCEDURE PROC_FINALIZAR_EVENTO (
    P_COD_EVENTO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = 'No se encontro el evento indicado.';

  UPDATE EVENTOS SET REALIZADO = 1 WHERE COD_EVENTO = :P_COD_EVENTO;

  IF (ROW_COUNT > 0) THEN
  BEGIN
    RESULTADO = 1;
    MENSAJE_ERROR = '';
  END

  SUSPEND;
END
```
Sigue el contrato `RESULTADO`/`MENSAJE_ERROR` de `firebird-conventions` (SP invocado directo por la
app). El nombre no encaja con ninguno de los prefijos `PROC_GET_/LIST_/INS_/DEL_/VAL_` del catálogo
(es una acción de negocio puntual, no un CRUD genérico) — se mantiene descriptivo
(`PROC_FINALIZAR_EVENTO`, 22 caracteres, dentro del límite de 31) siguiendo el mismo criterio que ya
usa el propio formulario (`PROC_GRABAR_EVENTO`, `PROC_MODIFICAR_EVENTO`).

### Agregar `REALIZADO` a `PROC_GET_EVTOS_X_USUARIO` en vez de duplicar el procedure
Se evaluó crear un `PROC_GET_EVTOS_X_USUARIO_V2` para no tocar un procedure compartido, pero agregar
una columna de salida es un cambio de riesgo BAJO (ver proposal.md - Impact, relevado con
`JKMT_DONDE_SE_USA`): ningún consumidor existente (`abm/agendaEvento`,
`abm/agendaEventoTicketsNOUSAR`) se rompe por una columna nueva que no está obligado a leer. Duplicar
el procedure hubiera significado mantener dos copias de la misma consulta sin necesidad.

### Contacto del ticket: nueva llamada a `PROC_GET_INFO_TICKET_PORTAL` en `abrirModalEditarEvento`
Hoy `PROC_GET_INFO_TICKET_PORTAL` solo se invoca una vez al cargar el formulario (si vino
`?nroTicket=` por URL), para prellenar el asunto de un evento nuevo. Para mostrar el contacto en la
modal de **cualquier** evento con ticket asociado (no solo el que originó la URL), hace falta invocar
este webservice también dentro de `abrirModalEditarEvento`, con el `COD_RECLAMO` del evento que se
está abriendo. No se reutiliza la variable `asuntoTicket` cacheada porque corresponde a un ticket
distinto (el de la URL, no necesariamente el del evento clickeado).

## Risks / Trade-offs

- [`PROC_FINALIZAR_EVENTO` no valida quién finaliza] → Igual que el resto de los webservices de este
  formulario (`PROC_GRABAR_EVENTO`, `PROC_MODIFICAR_EVENTO`), no hay control de permisos a nivel SP;
  el control de acceso lo da el JS (botón oculto para `_es_cliente = true`), consistente con el
  patrón ya usado en `#btnVerTicket`.
- [Agregar `REALIZADO` a `PROC_GET_EVTOS_X_USUARIO` es una columna más en cada fila del calendario] →
  Impacto de performance despreciable (un `SMALLINT` más por fila, ya se hace `SELECT DISTINCT` sobre
  pocas columnas).
- [Nueva llamada a `PROC_GET_INFO_TICKET_PORTAL` por cada apertura de modal con ticket asociado] →
  Mismo webservice ya usado por el formulario, sin BLOB pesado en la respuesta salvo
  `PEDIDO_NORMALIZADO`; no se usa ese campo en la modal, solo `CONTACTO`.
