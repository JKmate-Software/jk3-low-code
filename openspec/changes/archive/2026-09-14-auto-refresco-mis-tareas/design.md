## Context

Ver proposal.md - Why. La vista `170421183-misTareas` ya recarga el tablero completo con la función
`recargarTareas()` (declarada en `170421183-FORM_SCRIPTS.js`), que llama a
`WebserviceJKMT.Ejecutar('GET_ASIGNACION_DESARROLLADORES', ...)` y repinta `.kanban-list` +
`GRID_ARCHIVADOS`. Hoy esa función solo se dispara en `onLoad` y tras acciones puntuales del usuario
(archivar/desarchivar, guardar edición, etc. — ver usos en `170421183-FORM_SCRIPTS.js:394,513,569,847`).
El formulario ya tiene un `setInterval` propio (`timerIntervalId`, en `actualizarTimerDisplays`,
línea ~690) para refrescar cada segundo el cronómetro de la tarea en curso — no relacionado con este
change, pero hay que evitar colisión de nombres.

## Goals / Non-Goals

**Goals:**
- Reusar `recargarTareas()` tal cual existe hoy como único punto de recarga, tanto para el botón
  manual como para el polling automático (sin duplicar la llamada al webservice).
- Introducir un `setInterval` nuevo, independiente del `timerIntervalId` existente, para el polling
  de 5 minutos.

**Non-Goals:**
- No se rediseña `recargarTareas()` ni el layout del tablero kanban.
- No se implementa ningún mecanismo push/websocket del lado servidor (ver proposal.md - Fuera de
  alcance).

## Decisions

- **Reusar `recargarTareas()` sin modificarla**: tanto el click del botón nuevo como el `setInterval`
  del polling llaman directamente a `recargarTareas()`, la misma función que ya usa `onLoad`. Evita
  duplicar la llamada a `GET_ASIGNACION_DESARROLLADORES` y mantiene un solo lugar donde arreglar bugs
  de recarga. Alternativa descartada: escribir una función de recarga "liviana" nueva solo para el
  botón/polling — se descarta porque duplicaría lógica ya cubierta por `recargarTareas()`.
- **Nombre del intervalo nuevo**: `pollingRecargaTareasId` (variable a nivel de `SCRIPT`, inicializada
  en `null`). Se elige un nombre distinto de `timerIntervalId` (que ya existe para el cronómetro de
  tarea activa) para no pisarlo ni confundir ambos mecanismos al leer el código.
- **Detección de "fila en edición" para pausar el refresco automático**: se usa la visibilidad del
  modal de alta/edición de tarea (`$('#modal-agregar-tarea').is(':visible')`) como señal de "hay una
  edición en curso" — es el mismo modal que ya controlan `editandoTarea`/`agregandoTarea`
  (`170421183-FORM_ONLOAD.js:96-100`), no hace falta un flag nuevo. Si el modal está visible cuando
  dispara el `setInterval`, se omite ese ciclo (no se llama a `recargarTareas()`) y el intervalo sigue
  corriendo para reintentar en el próximo ciclo de 5 minutos. Alternativa descartada: refrescar
  igual pero preservar el modal abierto con sus datos — más complejo y con más superficie de bugs
  (habría que reconciliar el estado del formulario del modal contra el tablero recién repintado) para
  un beneficio marginal frente a simplemente posponer el ciclo.
- **Alta/baja del `setInterval`**: se arranca en el evento de formulario `onLoad` (mismo evento donde
  hoy se llama `recargarTareas()` por primera vez, `170421183-FORM_ONLOAD.js:17`) y se limpia
  (`clearInterval`) en `onUnload` del formulario `170421183-misTareas` (evento a crear con
  `crear_evento_formulario`, no existe todavía — hoy no hay ningún `onUnload` para este formulario).
- **Botón "Refrescar"**: control de tipo botón nuevo (via `crear_control`), ubicado junto al resto de
  los controles de la cabecera del tablero (ver mockup en proposal.md). Ancho vía `RESPONSIVE`
  (clase Bootstrap), sin estilos en línea. Su evento de click (via `crear_evento_control`) solo llama
  a `recargarTareas()` — nada de lógica adicional.

## Risks / Trade-offs

- [El polling corre igual si el usuario deja la pestaña en segundo plano largo tiempo] → Riesgo bajo:
  son 12 llamadas/hora como máximo a un webservice ya invocado hoy en cada acción del tablero: no
  agrega carga significativa. No se agrega detección de pestaña inactiva (`document.hidden`) en este
  change — fuera de alcance según proposal.md; se puede revisar en un change futuro si se detecta
  impacto real.
- [Confundir el `setInterval` nuevo con el `timerIntervalId` ya existente] → Mitigado con nombre
  distintivo (`pollingRecargaTareasId`) y comentario explícito en el código señalando que son dos
  mecanismos independientes (cronómetro de tarea activa vs. polling de recarga del tablero).
