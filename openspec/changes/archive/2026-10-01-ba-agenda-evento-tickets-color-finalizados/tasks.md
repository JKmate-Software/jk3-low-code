## 1. Inspección del formulario (bloqueante para todo lo demás)

- [x] 1.1 Tomar `abm/agendaEventoTickets` con `tomar_formulario_inspeccion` y leer su `AGENTS.md` +
      `dependencias/dependencias.json`; verificar completado listando los archivos ya montados en
      `JK3-ADA/Forms/`. Formulario `COD_PROCESO_SISTEMA = -11185`, montado en
      `JK3-ADA/Inspect/-11185-agendaEventoTickets/` (modo inspección — no trae `AGENTS.md` ni
      `dependencias/dependencias.json`, son artefactos de un checkout de desarrollo real; se toma
      recién en la sección 3 al implementar).
- [x] 1.2 Con `obtener_estado_formulario`, identificar el control real de calendario/agenda, su tipo,
      y el webservice/SP que lo alimenta; verificar completado dejando anotados sus IDs/nombres reales
      (reemplazan cualquier nombre genérico usado en este change). Control: `CONTROL_CALENDARIO_MODAL`
      (`COD_PROCESO_SISTEMA_CONTROL = 170422551`, tipo 29, HTML/FullCalendar). Pintado en
      `pintarEventos()` dentro de `FORM_SCRIPTS`. SPs: `PROC_GET_EVTOS_X_USUARIO` (agente interno) y
      `PROC_GET_EVTOS_X_USU_CLIENTE` (portal cliente).
- [x] 1.3 Revisar el SP identificado (`extract_ddl`/`query_database` sobre `RDB$PROCEDURES`) y
      confirmar si ya devuelve algo que permita saber si el ticket (`COD_RECLAMO`) está finalizado, o
      si solo devuelve `COD_RECLAMO` crudo; verificar completado documentando la respuesta (sí/no) y
      el nombre exacto de la tabla/columna de estado del ticket (`RECLAMOS.ESTADO` o equivalente) y el
      valor que representa "finalizado". Ninguno de los dos SP devuelve `COD_RECLAMO` ni nada del
      estado. Cadena real: `EVENTOS.COD_RECLAMO → RECLAMOS → DET_RECLAMOS_CLIENTES.COD_RESULTADO_
      RECLAMO → RESULTADOS_RECLAMOS.COD_ESTADO_RECLAMO → ESTADOS_RECLAMOS.FINALIZADO` (`SMALLINT`,
      1=finalizado) — mismo join que usa el procedure existente `PROC_GET_ESTADO_RECLAMO_FINALIZ`.
- [x] 1.4 Con el resultado de 1.3, elegir explícitamente la Rama A (cliente) o la Rama B (SP) de
      `design.md` antes de seguir con la sección 2 o 3 correspondiente; verificar completado dejando
      registrada la elección y su motivo. **Rama B** — ningún SP expone `COD_RECLAMO` ni estado, no hay
      nada en el cliente para resolver esto sin tocar los SP.

## 2. Rama B — si el SP no expone el estado del ticket (solo si 1.4 la eligió)

- [x] 2.1 Correr `JKMT_DONDE_SE_USA(PROCEDIMIENTO_IN => '<nombre_real_del_sp>', WEBSERVICE_IN =>
      NULL, REPORTE_IN => NULL, BROWSER_IN => NULL)` y agregar cada consumidor encontrado a la sección
      `Impact` de `proposal.md` con su riesgo (agregar campo de salida nuevo = BAJO, salvo que el
      relevamiento muestre otro tipo de cambio simultáneo); verificar completado con `Impact`
      actualizado. `PROC_GET_EVTOS_X_USUARIO`: consumido también por `abm/agendaEvento` además de este
      formulario (riesgo BAJO). `PROC_GET_EVTOS_X_USU_CLIENTE`: único consumidor es
      `abm/agendaEventoTickets` (riesgo BAJO).
- [x] 2.2 Escribir el script SQL de alteración del SP (agrega el campo de salida nuevo, p. ej.
      `TICKET_FINALIZADO SMALLINT` con 0/1, resuelto contra la tabla/columna de estado confirmada en
      1.3, sin tocar el contrato de retorno existente del SP si no lo tenía) en
      `db-scripts/agendaEventoTickets/pendientes/<nombre>.sql`, sin ejecutarlo; verificar completado
      con el archivo creado y revisado contra `firebird-conventions` (naming, `SMALLINT` para el
      flag). Son dos SP a alterar (uno por cada rama de 1.2), dos archivos separados:
      `agrega-ticket-finalizado-evtos-x-usuario.sql` y
      `agrega-ticket-finalizado-evtos-x-usu-cliente.sql`.
- [x] 2.3 Pedir confirmación explícita del desarrollador antes de aplicar el script; si el agente
      puede ejecutarlo (`query_database`), hacerlo recién tras la confirmación y mover el archivo a
      `db-scripts/agendaEventoTickets/aplicados/<AAAAMMDD>-<nombre>.sql`; si no puede, esperar que el
      desarrollador confirme que lo corrió manualmente y recién ahí mover el archivo; verificar
      completado con el archivo en `aplicados/` y la confirmación registrada. El desarrollador corrió
      ambos scripts manualmente ("ya los corri"); verificado con `extract_ddl` que ambos procedures ya
      tienen `TICKET_FINALIZADO` en su `RETURNS`. Movidos a
      `aplicados/20260930-agrega-ticket-finalizado-evtos-x-usuario.sql` y
      `aplicados/20260930-agrega-ticket-finalizado-evtos-x-usu-cliente.sql`.

## 3. Implementación del color en el calendario

- [x] 3.1 Si Rama A (o ya aplicada la 2.3 de Rama B): implementar en el JS del evento de
      renderizado/pintado del control de calendario (nombre real confirmado en 1.2, vía
      `crear_evento_control`/edición del `.js` si el evento ya existe) la lógica que aplica el color
      diferenciado cuando el ticket está finalizado, siguiendo `jk3-javascript-conventions` (jQuery,
      sin lógica inline extensa, `WebserviceJKMT.Ejecutar` si hace falta una llamada adicional);
      verificar completado corriendo `compilar_y_previsualizar` y releyendo en frío el
      `form.json`/`form.html` (buscando el ID puntual del control/evento tocado). Implementado
      editando directo `eventos/170421186-FORM_SCRIPTS.js` (evento ya existente): en `pintarEventos()`,
      `colorEvento` ahora prioriza `REALIZADO` (verde, preexistente) y agrega
      `TICKET_FINALIZADO === 1 → '#6c757d'` (gris) antes de caer al color de agenda por defecto.
      Nota de proceso: el `formId` correcto es `170421186` (COD_PROCESO_SISTEMA) — había un registro
      duplicado huérfano (`-11185`, mismo `PROCESO`) que confundió la investigación inicial y rompía
      `SIS_GET_DEFINICIONES_ABM` (singleton select); el desarrollador lo eliminó desde el diseñador de
      JK3. `compilar_y_previsualizar(170421186)` → `exitoso: true`, verificado en DB
      (`PROCESOS_SISTEMAS_EVENTOS`, fila de hoy con el JS actualizado).
- [x] 3.2 Confirmar visualmente en la vista previa del formulario (`abrir_vista_previa_formulario`/
      `capturar_vista_previa_formulario`) que un evento de un ticket finalizado se ve con el color
      diferenciado y uno de un ticket activo (o sin ticket) conserva el color por defecto; verificar
      completado con la captura o descripción explícita de lo visto. Confirmado explícitamente por el
      desarrollador: probó el calendario real y los colores se ven como se esperaba.

## 4. Testing automatizado (Playwright)

- [ ] 4.1 Agregar/actualizar `playwright/specs/agendaEventoTickets.spec.js` con un caso que verifique
      que un evento de un ticket finalizado se renderiza con el color diferenciado y uno de un ticket
      activo/sin ticket con el color por defecto; verificar completado con el spec corriendo en verde
      contra la instancia local. **Pendiente a pedido del desarrollador** (2026-09-30): la verificación
      manual (3.2) ya confirmó el comportamiento; el spec automatizado queda para una sesión posterior,
      no bloquea el archivado de este change.
- [ ] 4.2 Si los tests de este formulario fallan por motivos no relacionados a este cambio (ya
      reportado como un problema conocido de `abm/agendaEventoTickets`, ver `proposal.md` - Impact):
      no insistir en hacerlos pasar — cortar la iteración, dejar constancia de qué test falla y por
      qué no está relacionado, y avisar al desarrollador. **N/A** mientras 4.1 esté pendiente.
