**Tarea JKmate:** #6159 -- Agenda Evento Tickets: permitir cantidad variable de asistentes (hoy fija en 2)

## Why

El modal de evento de `agendaEventoTickets` (change `flc-agendaeventotickets`, archivado
2026-09-24) topea la cantidad de asistentes en 2 (agenda principal + hasta 2 asistentes, 3 agendas
en total), con 2 `<select>` fijos (`ddlAsistente1`, `ddlAsistente2`) y una validación cliente que
rechaza expresamente un cuarto asistente. Ese límite fue una decisión de diseño del change
original, no una restricción de la base: los stored procedures que arman/validan la coordinación
(`PROC_CHECK_DISPONIB_AGENDAS`, `PROC_INS_EVENTO_ASISTENTES`, `PROC_GET_EVENTO_ASISTENTES`) ya
reciben/devuelven listas de largo variable vía CSV. La demanda real de coordinación de eventos
necesita más de 2 asistentes, así que corresponde levantar el tope en la capa de UI/JS, que es la
única capa donde existe.

## What Changes

- El modal de "nuevo evento"/"editar evento" reemplaza los 2 `<select>` fijos de asistente
  (`ddlAsistente1`, `ddlAsistente2`) por una lista dinámica: botón "Agregar asistente" que agrega
  una fila de combo, y un control por fila para quitarla.
- El JS del modal (`FORM_onLoad`/`FORM_SCRIPTS` de `agendaEventoTickets`) generaliza el armado de
  `P_AGENDAS` (para `PROC_CHECK_DISPONIB_AGENDAS`) y `P_ASISTENTES` (para
  `PROC_INS_EVENTO_ASISTENTES`) para iterar sobre N filas dinámicas en vez de leer 2 combos fijos
  por nombre.
- La precarga al editar un evento existente (vía `PROC_GET_EVENTO_ASISTENTES`) generaliza para
  crear una fila de asistente por cada registro devuelto, sin tope de 2.
- Se elimina la validación cliente que hoy rechaza explícitamente un cuarto asistente (sin
  reemplazarla por otro tope arbitrario, salvo limitación razonable de UX a acordar en diseño).
- Sin cambios en `PROC_CHECK_DISPONIB_AGENDAS`, `PROC_INS_EVENTO_ASISTENTES`,
  `PROC_GET_EVENTO_ASISTENTES`, `PROC_GRABAR_EVENTO` ni `PROC_MODIFICAR_EVENTO`: ya soportan listas
  de largo variable, confirmado en el análisis de la tarea #6159.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `agenda_evento_tickets/asistentes-multiples`: el requirement "El modal de evento admite hasta dos
  asistentes además de la agenda principal" (tope de 3 agendas por evento) se reemplaza por soporte
  de una cantidad variable de asistentes (sin tope fijo bajo), incluyendo el escenario que hoy
  rechaza expresamente un cuarto asistente.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/-11185-agendaEventoTickets/` (`agendaEventoTickets`,
  `COD_PROCESO_SISTEMA -11185`). Control `CONTROL_CALENDARIO_MODAL` (HTML embebido en la propiedad
  `TEXTO`, modal `#modalNuevoEvento`) y el JS de `FORM_onLoad`/`FORM_SCRIPTS`.
- **Tools MCP para el cambio estructural**: `modificar_control` (el modal es HTML embebido, no
  controles JK3 individuales — no aplica `crear_control`/`eliminar_control` fila por fila); edición
  directa de los `.js` en `eventos/` para el código de `FORM_onLoad`/`FORM_SCRIPTS` (eventos ya
  existentes). Toda tanda de cambios termina con `compilar_y_previsualizar` + relectura en frío de
  `form.json`/`form.html`.
- **Cambios de BD**: sin cambios de esquema ni de stored procedures — los 3 procedures involucrados
  (`PROC_CHECK_DISPONIB_AGENDAS`, `PROC_INS_EVENTO_ASISTENTES`, `PROC_GET_EVENTO_ASISTENTES`) ya
  aceptan/devuelven listas de largo variable.
- **Dependencias nuevas**: ninguna. Los 5 webservices relevantes
  (`PROC_GRABAR_EVENTO`, `PROC_MODIFICAR_EVENTO`, `PROC_INS_EVENTO_ASISTENTES`,
  `PROC_CHECK_DISPONIB_AGENDAS`, `PROC_GET_EVENTO_ASISTENTES`) ya están linkeados al formulario
  (verificado con `listar_webservices_del_formulario`, 15 webservices linkeados en total); no
  figuran en `dependencias/dependencias.json` (desactualizado respecto al estado real del
  formulario), pero no se linkea nada nuevo en este change.
- **Fuera de alcance**: `agendaEvento` (formulario compartido, no tocado), cambios en los stored
  procedures involucrados, migración de eventos históricos.
