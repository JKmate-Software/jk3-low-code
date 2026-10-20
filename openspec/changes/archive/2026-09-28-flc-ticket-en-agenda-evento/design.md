## Context

`abm/agendaEventoTickets` (`JK3-ADA/Forms/170421186-agendaEventoTickets`) ya distingue vista
coordinación (`DE_CREAR = 1`) de vista cliente (fila en `CLIENTES_USUARIOS`), y ya carga eventos de
tickets via 2 SPs (confirmados con `JKMT_DONDE_SE_USA`, ninguno declarado en
`dependencias/dependencias.json` de este formulario):
- `PROC_GET_EVTOS_X_USU_CLIENTE` para la vista cliente (ver
  `openspec/specs/agenda_evento_tickets/vista-cliente/spec.md`), usado solo por este formulario.
- `PROC_GET_EVTOS_X_USUARIO` para la vista coordinación, usado también por `abm/agendaEvento` (otro
  formulario de agenda, sin la lógica de tickets) — cualquier cambio a este SP debe limitar a agregar
  columnas de salida nuevas, nunca tocar las existentes ni los parámetros.

El calendario y la modal de evento son mayormente HTML/JS armado dinámicamente en los eventos del
formulario (no controles Low-Code declarativos simples), a juzgar por los IDs vistos en
`playwright/specs/agendaEventoTickets.spec.js` (`#modalNuevoEvento`, `.ddlAsistenteDinamico`
generados dinámicamente, etc.).

Este checkout de la instancia ya tiene tomados algunos eventos de este formulario (`FORM_ONLOAD`,
`FORM_SCRIPTS`, `GRIDAGENDAS_SELECCIONFILA` en `eventos/eventos.json`), pero no está confirmado que
sean los que pintan el calendario o arman la modal de evento — el desarrollador que aplique este
change debe inspeccionar el formulario (`obtener_estado_formulario`) y, si hace falta, tomar los
eventos puntuales que falten para ubicar el código real antes de editar. Ver proposal.md - Why/What
Changes.

## Goals / Non-Goals

**Goals:**
- Mostrar el ticket asociado de un evento (número + cliente) en el calendario y en la modal, en
  ambas vistas.
- Dar acceso directo al detalle del reclamo desde la modal, solo en coordinación.

**Non-Goals:**
- No se diseña una pantalla nueva de detalle de ticket — se reutiliza la navegación ya existente en
  el ERP hacia un reclamo (a identificar durante la implementación, ver Open Questions).
- No se agrega el botón de detalle a la vista cliente (queda para una tarea futura, ver
  proposal.md).
- No se rediseña el modelo de datos de `EVENTOS`/`RECLAMOS` — se asume que `EVENTOS.COD_RECLAMO` y el
  join a cliente vía `RECLAMOS` ya alcanzan (según lo indicado en la tarea JKmate #6178).

## Decisions

### El prefijo de ticket se arma en JS al pintar el evento, no en el SP
El SP que alimenta el calendario debe exponer `COD_RECLAMO` (y los datos de cliente, ver decisión
siguiente) como columnas de salida separadas; el armado del string "`<ticket>` - `<texto del
evento>`" se hace en el JS que pinta cada evento en el calendario, no concatenado dentro del SP.
- **Por qué**: mantiene el SP devolviendo datos estructurados (reutilizable, testeable) y deja la
  presentación (separador, formato) del lado del cliente, donde ya vive el resto del armado visual
  del calendario.
- **Alternativa descartada**: concatenar el prefijo dentro del SP — acopla presentación a la capa de
  datos y complica cualquier otro consumidor futuro de ese mismo SP.

### Extender los SPs existentes del calendario en vez de agregar una llamada por evento
Los campos de ticket/cliente se agregan como columnas de salida nuevas a `PROC_GET_EVTOS_X_USU_CLIENTE`
(vista cliente) y `PROC_GET_EVTOS_X_USUARIO` (vista coordinación), en vez de resolver el cliente con
una llamada a un webservice nuevo por cada evento con ticket.
- **Por qué**: `jk3-javascript-conventions` prohíbe invocar el mismo webservice en loop; resolver el
  cliente evento por evento violaría esa regla. Traerlo ya resuelto en la misma fila del SP evita el
  problema de raíz.
- **Impacto de BD**: agregar una columna de salida a un SP existente es un cambio de riesgo BAJO
  (ver tabla de impacto de `jkmate-propose`) siempre que no se toquen columnas ni parámetros
  existentes. El script correspondiente se escribe en
  `db-scripts/agendaEventoTickets/pendientes/<nombre>.sql` (nunca se ejecuta directo), siguiendo la
  regla de seguridad de datos del repo.

### Naming del webservice si hace falta uno nuevo
Si el join a cliente no puede resolverse extendiendo el SP existente y hace falta un SP/webservice
nuevo, su nombre sigue la convención de `firebird-conventions`/`jk3-javascript-conventions`:
`PROC_GET_<algo>` del lado SP, webservice con el mismo nombre exacto (sin prefijo `WS-`), dado de
alta con `crear_webservice_desde_procedure`.

## Risks / Trade-offs

- **`PROC_GET_EVTOS_X_USUARIO` es compartido con `abm/agendaEvento`** → mitigación: el script de BD
  se limita a agregar columnas de salida nuevas, sin tocar columnas existentes ni parámetros —
  `abm/agendaEvento` sigue funcionando igual, simplemente ignora las columnas nuevas.
- **Convención de navegación al detalle de un reclamo no identificada aún** → mitigación: antes de
  implementar el botón, confirmar con el desarrollador o revisando otras pantallas del ERP cuál es
  la forma vigente de abrir el detalle de un `RECLAMOS` (querystring a un formulario, browser,
  reporte, etc.) en vez de inventar una nueva.
- **No está confirmado que los eventos ya tomados sean los que pintan el calendario/modal** →
  mitigación: quien aplique el change debe inspeccionar el estado real (`obtener_estado_formulario`)
  y tomar los eventos puntuales que falten antes de editar controles/eventos.

## Open Questions

- Convención concreta ya usada en el ERP para navegar al detalle de un `RECLAMOS` desde otra
  pantalla, que el botón "Ver ticket" debe reutilizar.

Esto no cambia el alcance, el comportamiento observable ni los criterios de aceptación ya fijados en
la spec — es un detalle de implementación a resolver durante el apply.
