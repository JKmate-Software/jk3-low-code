## Context

`abm/misTickets` (`170421172`) tiene hoy, en `form.html`, 9 controles `BADGE` fijos dentro del mismo
contenedor (`CONTROL_FORM_17042226`): `badge-todos` ("Todos", siempre activo por defecto) y 8 badges
de estado (`badge-iniciados`, `badge-iniciados-tramite`, `badge-tramite`, `badge-cancelados`,
`badge-pendientes`, `badge-agendados`, `badge-presupuesto-aprobados`, `badge-finalizados`). El id de
cada uno se mapea a un literal de `ESTADO` vía `badgeMap` (`JK3-ADA/Plantillas/Portal de
Tickets/plantilla.js` L862-872), consumido por un handler delegado `$(document).on("click",
".badge-filtro", ...)` (misma Plantilla, L920-931) que lee `data-filtro` (seteado desde `badgeMap` en
L916-918) y dispara `filtros:changed`, escuchado en
`eventos/170421172-FORM_SCRIPTS.js` L19-22 para recargar la grilla vía `PROC_GET_TICKETS_CLIENTE_PORTAL`
(`P_ESTADO`).

Contra el catálogo real (`ESTADOS_RECLAMOS`, confirmado por `query_database`), ese mapeo está
desalineado (ver proposal.md - Why): 2 badges rotos, 3 muestran estados no marcados visibles, 3
estados visibles sin badge. Ya existe `PROC_GET_ESTADOS_FILTRO` (`SELECT COD_ESTADO_RECLAMO, ESTADO
FROM ESTADOS_RECLAMOS WHERE VISIBLE_FILTRO = 1 ORDER BY ORDEN_FILTRO`), declarado como dependencia de
`misTicketsInterno` pero no invocado desde ningún evento de ningún formulario hoy, y no linkeado a
`misTickets`.

`ESTILOS_ESTADO` (misma Plantilla, L712-737) es el objeto que da color/clase de badge por `ESTADO`;
lo usan `misTickets`, `misTicketsInterno` (solo para `_COLOR_TICKET`, color del número de ticket — ya
no hay badge de ESTADO visible en su grilla) y `detalleTicketInterno`.

## Goals / Non-Goals

**Goals:**
- Que la fila de badges de filtro de `misTickets` refleje siempre `ESTADOS_RECLAMOS` real, sin
  requerir un cambio de JS cuando el catálogo cambia.
- Que todo `ESTADO` con `VISIBLE_FILTRO = 1` tenga badge de filtro y color propio.

**Non-Goals:**
- No se toca `misTicketsInterno` ni `detalleTicketInterno` salvo el agregado aditivo a
  `ESTILOS_ESTADO` (ninguno usa hoy badges de filtro por ESTADO; `misTicketsInterno` ya migró a
  bandejas por `RESULTADO` en `flcd-reorganizar-mis-tickets-interno`).
- No se cambia `badgeMapFacturas` ni el mecanismo de badges de facturas (mismo handler delegado, pero
  mapa de datos distinto, fuera de alcance).
- No se agrega una columna de color a `ESTADOS_RECLAMOS`: el color sigue viviendo en
  `ESTILOS_ESTADO` del lado JS (ver Decisión D2).
- No se corrige el resto de literales muertos que puedan quedar en `ESTILOS_ESTADO`/`badgeMap`
  (`"INICIADO"`, `"PENDIENTE"`) más allá de dejar de usarlos desde `misTickets` — no se detectó otro
  consumidor, pero no se borran por si acaso (ver Riesgos).

## Decisions

**D1 — Badges de estado 100% dinámicos, `badge-todos` se mantiene fijo.**
En `onLoad` de `misTickets`, invocar `PROC_GET_ESTADOS_FILTRO` y, por cada fila, inyectar un
`<span class="badge badge-pill badge-filtro">` dentro de un contenedor nuevo (ej.
`#contenedor-badges-estado`), con `data-filtro="<ESTADO>"` y `data-cod-estado="<COD_ESTADO_RECLAMO>"`.
El handler delegado `.badge-filtro` de la Plantilla ya funciona sin cambios porque lee `data-filtro`
del elemento clickeado, no depende de `badgeMap`. Se eliminan los 8 controles `BADGE` fijos de estado
del diseñador (quedan huérfanos en cuanto se arman por JS) y se agrega un control contenedor (`DIV`)
vacío en su lugar, dentro de `CONTROL_FORM_17042226`. `badge-todos` sigue siendo un control fijo del
diseñador (no depende de ningún catálogo) y se marca `badge-activo` por defecto, igual que hoy.
*Alternativa descartada*: dejar los 9 badges fijos y solo corregir los literales de `badgeMap` a
mano. Se descarta porque no resuelve el problema de fondo (vuelve a desalinearse ante el próximo
`ESTADO` nuevo/renombrado) y es exactamente lo que pide no repetir la tarea 6465.

**D2 — Color de badge sigue en `ESTILOS_ESTADO` (JS), se completa de forma aditiva.**
Se agregan a `ESTILOS_ESTADO` las 3 entradas faltantes (`NUEVO`, `RESUELTO`,
`ESPERANDO SU RESPUESTA`), eligiendo badge/color no usado para mantener distinción visual con los
estados ya mapeados (ver tasks.md para el detalle exacto de clase/hex elegido). No se renombra ni se
quita ninguna entrada existente → impacto BAJO sobre `misTicketsInterno`/`detalleTicketInterno`
(agregar clave nueva, ningún consumidor la usaba). *Alternativa descartada*: agregar una columna
`COLOR`/`BADGE` a `ESTADOS_RECLAMOS` y resolver el color 100% desde la base. Se descarta por alcance
— requiere DDL + UPDATE de 9 filas solo para resolver un problema que hoy son 3 estados puntuales, y
la paleta de colores (`badge-azul`, `badge-amarillo`, etc.) es un concepto del lado JS (compartido con
`FAMILIA_POR_BADGE_ESTADO`/`PALETA_POR_FAMILIA_Y_FONDO` de otros formularios) sin equivalente en la
base hoy.

**D3 — `PROC_GET_ESTADOS_FILTRO` se linkea a `misTickets` vía `linkear_webservice_formulario`, no se
crea de nuevo.** El procedure y su webservice ya existen (usados hoy solo por `misTicketsInterno` como
dependencia declarada, sin invocarse desde ningún evento). Se reutiliza tal cual, sin modificar su
SQL.

## Risks / Trade-offs

- [El badge "Todos" no se valida contra `ESTADOS_RECLAMOS`] → No aplica: es un valor especial
  (`filtro: "todos"`) manejado explícitamente en `cargarTickets` (`P_ESTADO = undefined`), no un
  `ESTADO` real.
- [`ESTILOS_ESTADO`/`badgeMap` quedan con literales muertos (`"INICIADO"`, `"PENDIENTE"`) tras este
  change] → Riesgo bajo, cosmético (código sin uso, no se ejecuta). Se deja fuera de alcance; si se
  quiere limpiar, es una task aparte una vez confirmado que ningún otro formulario los usa.
- [`NUEVO` tiene `ORDEN_FILTRO` nulo hoy] → Sin corregir el dato, aparecería primero o al final según
  cómo Firebird ordene `NULL` en `ASC`, en vez de en una posición intencional. Se resuelve con un
  `UPDATE` puntual en `db-scripts/mis_tickets/pendientes/`, con confirmación explícita antes de
  aplicar (ver proposal.md - Impact).
- [Quitar los 8 controles `BADGE` fijos y reemplazarlos por HTML armado en JS cambia cómo se ve el
  formulario en el diseñador de JK3] → Aceptado: es el mismo patrón ya usado por
  `misTicketsInterno` para `BANDEJAS_TRABAJO`/`BANDEJAS_CERRADOS` (cards armadas 100% por JS, sin
  control fijo por card).

## Migration Plan

1. Confirmar con el desarrollador el `UPDATE` de `ORDEN_FILTRO` para `NUEVO` antes de aplicarlo
   (flujo de `db-scripts/`, ver tasks.md).
2. Aplicar cambios de estructura (`eliminar_control` x8, `crear_control` contenedor,
   `linkear_webservice_formulario`) y de JS en una sola tanda, `compilar_y_previsualizar` al final.
3. Verificación visual en vista previa: confirmar que aparecen los 6 estados visibles reales
   (`EN TRÁMITE`, `FINALIZADO`, `NUEVO`, `RESUELTO`, `CANCELADO`, `ESPERANDO SU RESPUESTA`) en el
   orden de `ORDEN_FILTRO`, cada uno con color propio, y que filtrar por cada uno trae los tickets
   esperados.
- Sin rollback de código especial: si algo falla, revertir el commit del formulario (las tools MCP
  versionan en la BD, no hay migración de datos irreversible salvo el `UPDATE` del paso 1, que tiene
  su propio rollback en `db-scripts/mis_tickets/rollback/`).
