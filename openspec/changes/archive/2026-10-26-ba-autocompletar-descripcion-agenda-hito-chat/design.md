## Context

`abm/agendaEventoTickets` (`170421186-agendaEventoTickets`) resuelve `descripcionTicket` dentro de
`iniciarAgendaEventoTickets` (evento `FORM_SCRIPTS`), en el callback de `PROC_GET_INFO_TICKET_PORTAL`
(cuando hay `nroTicket` en la URL). `abrirModalNuevoEvento` lee esa variable de closure y la vuelca a
`#txtDescripcion` recién cuando el usuario abre el modal — ver `proposal.md - Impact` para la línea
exacta y `agendaEventoTickets/precarga-automatica-segun-origen/spec.md` para el contrato vigente.

`PROC_GET_HITOS_TICKET_PORTAL` ya existe y ya está linkeado como dependencia de
`170421176-detalleTicketInterno` (devuelve, entre otros campos, `TEXTO_HITO`, `ES_MENSAJE_CLIENTE` y
el orden cronológico vía `FECHA_ORDEN`/`FECHA_HORA`/`COD_MENSAJE_CLIENTE`) — es el mismo SP que usa
`detalleTicketInterno` para pintar el chat completo del ticket.

## Goals / Non-Goals

**Goals:**
- Resolver el fallback de `descripcionTicket` sin tocar `abrirModalNuevoEvento` ni el contrato de
  `#ddlAgendaPrincipal`/`#panelAgendas` (Requirements no relacionados de la misma spec).
- Reutilizar `PROC_GET_HITOS_TICKET_PORTAL` tal cual existe hoy, sin modificar su firma ni su SQL.

**Non-Goals:**
- No se toca la lógica de creación de hitos/mensajes del chat (`PROC_INS_MEN_TICKET_PORTAL` y
  relacionados) — fuera de alcance según `proposal.md`.
- No se agrega autocompletado al editar una agenda ya existente (`abrirModalEditarEvento` ya lee
  `DESCRIPCION` desde `PROC_GET_EVENTO_X_CODIGO`, sin relación con este fallback).

## Decisions

### 1. Dónde resolver el fallback: en el mismo callback de `PROC_GET_INFO_TICKET_PORTAL`, no en paralelo

Se llama a `PROC_GET_HITOS_TICKET_PORTAL` **solo cuando** `PEDIDO_NORMALIZADO` viene nulo/vacío,
dentro del propio callback de éxito de `PROC_GET_INFO_TICKET_PORTAL` (línea ~899-911 actual), antes
de invocar `marcarOrigenResuelto()`. Alternativa descartada: dispararla siempre en paralelo junto a
`PROC_GET_INFO_TICKET_PORTAL` — se descarta porque en el caso mayoritario (`PEDIDO_NORMALIZADO` con
contenido) sería una llamada de red innecesaria a un SP que trae todo el historial de mensajes del
ticket.

Consecuencia: `marcarOrigenResuelto()` para el origen "ticket" se pospone hasta que also resuelva
(éxito o error) esta segunda llamada condicional — mismo patrón de sincronización que ya usa el
código para no aplicar la selección inicial de `#panelAgendas` a mitad de camino (ver
"Sincronización explícita..." en el spec vigente). Si `PROC_GET_HITOS_TICKET_PORTAL` falla, se loguea
el error (mismo patrón `BSAlert`/consola que el resto del archivo) y se continúa con
`descripcionTicket = ''` — no bloquea la apertura del formulario ni la precarga de agenda.

### 2. Selección del "primer mensaje del cliente": filtrar `ES_MENSAJE_CLIENTE = 1` y tomar el primero del array

`PROC_GET_HITOS_TICKET_PORTAL` ya devuelve las filas ordenadas por `FECHA_ORDEN, FECHA_HORA,
COD_MENSAJE_CLIENTE` (ver su SQL). El fallback toma `TEXTO_HITO` de la **primera** fila del array
resultante cuyo `ES_MENSAJE_CLIENTE === 1` (no necesariamente la fila 0 del array completo, que puede
ser un hito de sistema como `CAMBIO_ESTADO` si el ticket tuvo alguno antes del primer mensaje — caso
borde poco probable pero no descartable). Se usa `TEXTO_HITO` (ya resuelve
`MENSAJE_EDITADO`/`MENSAJE` según corresponda) en vez de `MENSAJE`, por consistencia con cómo
`detalleTicketInterno` ya renderiza el chat.

Se llama con `P_SOLO_VISIBLE_CLIENTE = 0` (no `1`): el primer mensaje del cliente siempre es visible
para el cliente por definición, pero pasar `0` evita depender de esa asunción si en el futuro cambia
el criterio de visibilidad del hito inicial.

### 3. Dependencia faltante: declarar `PROC_GET_HITOS_TICKET_PORTAL` en `agendaEventoTickets` antes de usarlo

`PROC_GET_HITOS_TICKET_PORTAL` no está en
`JK3-ADA/Forms/170421186-agendaEventoTickets/dependencias/dependencias.json` todavía (sí lo está en
`detalleTicketInterno`). Según la regla de este repo (`CLAUDE.md` / `AGENTS.md` del formulario,
sección de dependencias faltantes), no se linkea automáticamente: `tasks.md` incluye un paso
explícito para mostrarle al desarrollador la tabla de la dependencia detectada y esperar su
confirmación antes de `linkear_webservice_formulario`.

### 4. Parámetros del webservice: verificar contra `PARAMS_METODOS_WEBSERV`, no asumir

Por convención (`jk3-javascript-conventions`), el nombre de un parámetro registrado en el
webservice no siempre coincide con el nombre del parámetro en la firma del SP. La firma de
`PROC_GET_HITOS_TICKET_PORTAL` usa `P_COD_RECLAMO`/`P_SOLO_VISIBLE_CLIENTE`, y `recargarMensajes()`
en `detalleTicketInterno` ya lo invoca con `P_COD_RECLAMO` (sin pasar `P_SOLO_VISIBLE_CLIENTE`,
tratándolo como opcional/`undefined`). `tasks.md` incluye verificar los nombres reales registrados
(`consultar_parametros_webservice` o `PARAMS_METODOS_WEBSERV`) antes de armar la llamada en
`agendaEventoTickets`, en vez de asumir que coinciden con la firma del SP.

## Risks / Trade-offs

- **Carrera entre la apertura del modal y la resolución del fallback** → si el usuario abre "Nuevo
  Evento" (click en un slot del calendario) antes de que termine de resolver
  `PROC_GET_HITOS_TICKET_PORTAL`, `descripcionTicket` todavía puede estar vacía. Este riesgo ya
  existe hoy para `PEDIDO_NORMALIZADO` (mismo patrón: variable de closure resuelta de forma
  asíncrona, sin bloquear la UI) — se acepta el mismo comportamiento, sin agregar un spinner o
  bloqueo adicional que no pidió la tarea.
- **Falso positivo de "primer mensaje del cliente"** → si por algún dato legado existe un hito con
  `ES_MENSAJE_CLIENTE = 1` que en realidad no es el mensaje de creación del ticket (dato corrupto o
  migrado), el fallback mostraría ese texto igual. Mitigación: es editable por el usuario antes de
  grabar (Requirement "Preselección automática editable", sin cambios en este change).
