## Context

`abm/detalleTicketInterno` (`JK3-ADA/Forms/170421176-detalleTicketInterno`) renderiza gran parte de
su layout como bloques de HTML plano con JS de soporte en `FORM_SCRIPTS.js`, no como controles JK3
granulares uno por uno. Puntos ya confirmados en el código real de este formulario:

- El botón a ocultar ya existe como `<div id="btn-asociar-presupuesto">` dentro de la card
  "Presupuesto asociado" (`form.json`). Hoy se oculta (`$("#btn-asociar-presupuesto").parent().hide()`)
  solo cuando el ticket está en estado `FINALIZADO`/`CANCELADO`, dentro de
  `cargarInformacionTicket(datos)` (`eventos/170421176-FORM_SCRIPTS.js`).
- Existe un global `_usuario` con columnas de `USUARIOS` ya disponible de forma síncrona al cargar
  el script (`_usuario.DE_CREAR`, `_usuario.COD_USUARIO`, `_usuario.COD_SUCURSAL_LOGUEO`,
  `_usuario.CARGO` ya se usan en este mismo archivo). No hay evidencia en este repo de qué SP puebla
  `_usuario` — es un mecanismo compartido fuera de este formulario.
- El botón "Enviar mensaje interno" (`BUTTON_ENVIAR_INTERNO` → evento
  `170421176-17042177-BUTTON_ENVIAR_INTERNO_CLICK.js` → función `enviarMensajeInterno()`) ya invoca
  `WebserviceJKMT.Ejecutar("PROC_INS_MEN_TICKET_PORTAL", {...}, onSuccess, onError, true)` con
  `P_COD_RECLAMO: codReclamo` (global, sacado de `?nroTicket=` en la URL) y
  `P_COD_USUARIO: _usuario.COD_USUARIO`. Es el patrón a clonar para el submit de la nueva modal.
- `PROC_INS_MEN_TICKET_PORTAL` (ya linkeado, ver `dependencias.json`) ya soporta, en una sola
  invocación: mensaje interno (`P_MENSAJE` + `P_ES_INTERNO=1`), reasignar el ticket
  (`P_COD_USUARIO_DESTINO`, aplica a todos los inserts de `DET_RECLAMOS_CLIENTES` que dispare esa
  misma invocación) y guardar `PEDIDO_NORMALIZADO` (`P_PEDIDO_NORMALIZADO`). No requiere
  modificación.
- `cargarInformacionTicket(datos)` ya recibe `datos.PEDIDO_NORMALIZADO` (de
  `PROC_GET_INFO_TICKET_PORTAL`) y lo usa para pintar `#prev-pedido` — mismo valor a reusar para
  precargar la descripción de cotización.

## Goals / Non-Goals

**Goals:**
- Ocultar `btn-asociar-presupuesto` según permiso de usuario, sin romper el ocultamiento existente
  por estado de ticket.
- Agregar el botón/modal "Enviar Cotización Interna" reusando `PROC_INS_MEN_TICKET_PORTAL` tal
  cual existe hoy — sin nuevas invocaciones de red además de esa.
- Nuevo SP de solo lectura para listar usuarios con `PUEDE_PRESUPUESTAR = 1`.

**Non-Goals:**
- No se toca el mecanismo que puebla `_usuario` (login/sesión) — si al implementar se comprueba que
  `_usuario` NO refleja columnas nuevas de `USUARIOS` automáticamente, ese ajuste queda fuera del
  alcance de este formulario y hay que volver a levantarlo como hallazgo, no resolverlo acá.
- No se modifica `PROC_INS_MEN_TICKET_PORTAL` ni `PROC_GET_USUARIOS_ACTIVOS`.
- No se automatiza marcar `PUEDE_PRESUPUESTAR = 1` para ningún usuario (incluido el de Lore) — lo
  hace el desarrollador a mano después de aplicado el script de la columna.

## Decisions

**Columna nueva vs. tabla aparte para el permiso**: `PUEDE_PRESUPUESTAR SMALLINT DEFAULT 0` directo
en `USUARIOS`, siguiendo el mismo patrón que columnas de permiso ya existentes ahí
(`PUEDE_AUTORIZAR`, `DE_CREAR`, `ES_ADMIN` — confirmado en `PROC_GET_USUARIOS_ACTIVOS`). Una tabla
de permisos aparte sería sobre-ingeniería para un único flag booleano.

**SP nuevo dedicado (`PROC_GET_USUARIOS_PRESUPUESTAN`) en vez de modificar
`PROC_GET_USUARIOS_ACTIVOS`**: `PROC_GET_USUARIOS_ACTIVOS` ya lo consumen ~12 formularios
distintos (confirmado con `JKMT_DONDE_SE_USA('PROC_GET_USUARIOS_ACTIVOS', NULL, NULL, NULL)`
durante el análisis de esta propuesta). Agregar una columna ahí sería riesgo BAJO igual, pero un SP
nuevo y acotado (`SELECT COD_USUARIO, ALIAS FROM USUARIOS WHERE PUEDE_PRESUPUESTAR = 1 AND
(FECHA_BAJA IS NULL OR FECHA_BAJA >= 'TODAY') ORDER BY ALIAS`) no toca ningún consumidor existente y
es más simple de razonar. Mismo patrón sin contrato `RESULTADO`/`MENSAJE_ERROR` que
`PROC_GET_USUARIOS_ACTIVOS`/`PROC_GET_INFO_TICKET_PORTAL` (dataset de solo lectura vía `SUSPEND`,
sin validación de negocio posible).

**Reutilizar `PROC_INS_MEN_TICKET_PORTAL` para las 3 acciones del submit**: ya soporta mensaje +
reasignación + `PEDIDO_NORMALIZADO` en una sola llamada (ver Context). Evita crear un SP nuevo con
lógica que ya existe, y evita dos llamadas de red separadas para una sola acción de usuario.

**Efecto colateral conocido y aceptado**: el bloque de `P_PEDIDO_NORMALIZADO` dentro de
`PROC_INS_MEN_TICKET_PORTAL` inserta su propio mensaje automático ("<texto de
P_PEDIDO_NORMALIZADO>" tal cual, sin el formato pedido) en `MENSAJES_CLIENTES`, además del mensaje
interno formateado que pedimos vía `P_MENSAJE`. Con este submit van a aparecer dos mensajes
internos en el historial del ticket: el automático (texto crudo de la descripción de cotización) y
el formateado ("El usuario: ... cargó una cotización..."). Se acepta este duplicado por ser
comportamiento ya existente y estable del SP (no se modifica); si el desarrollador prefiere evitarlo
en el futuro, requeriría tocar `PROC_INS_MEN_TICKET_PORTAL` como propuesta aparte.

**Ocultamiento del botón por permiso**: agregar la condición de `_usuario.PUEDE_PRESUPUESTAR !== 1`
en el mismo bloque de `cargarInformacionTicket` que ya oculta `btn-asociar-presupuesto` por estado
final, en vez de en el chequeo síncrono de tope de archivo (como `_usuario.DE_CREAR === 0`) — ese
chequeo de tope de archivo redirige a otro formulario entero, comportamiento que no aplica acá (solo
se oculta un botón, no se bloquea el formulario completo).

**Modal nueva**: clonar el patrón ya usado por `abrirModalFinalizar()`/`abrirModalAgenda()` para
`abrirModalCotizacionInterna()` — misma convención de modal Bootstrap + función `abrirModalX()` ya
establecida en este formulario.

## Risks / Trade-offs

- [Riesgo] `_usuario` podría no reflejar `PUEDE_PRESUPUESTAR` automáticamente si el mecanismo que
  lo puebla usa una lista explícita de columnas en vez de `SELECT *` → Mitigación: primer paso de
  implementación es confirmarlo en un formulario de prueba antes de dar por sentado el resto del
  flujo; si no está disponible, es un hallazgo a reportar (afecta un mecanismo fuera de este
  formulario), no algo a resolver ad-hoc acá.
  **Resuelto en implementación (2026-09-30):** se confirmó el riesgo — `PROC_GET_USUARIO_JK3` (SP
  de login compartido, usado por `PROC_CREATE_ACCESS_TOKEN_*`) trae una lista explícita de columnas
  sin `PUEDE_PRESUPUESTAR`, y el desarrollador confirmó en vivo que `_usuario` no lo trae. En vez de
  modificar ese SP compartido (fuera de alcance de este formulario), el desarrollador aprobó un
  workaround acotado a este formulario: `cargarInformacionTicket` invoca
  `PROC_GET_USUARIOS_PRESUPUESTAN` (el mismo webservice ya creado para el select de la modal) una
  vez por carga de página y oculta `btn-asociar-presupuesto` si `_usuario.COD_USUARIO` no aparece en
  el resultado. Esto agrega UNA llamada de red extra en el `onLoad` del formulario — ya no se
  cumple el goal original de "cero llamadas nuevas" para esta capability puntual (el goal de "cero
  llamadas nuevas" de la sección de abajo seguía refiriéndose solo al flujo de "Enviar Cotización
  Interna", que no cambió). Arreglar `PROC_GET_USUARIO_JK3` para que `_usuario` refleje el flag
  directamente sigue pendiente como propuesta aparte, y en ese momento este workaround podría
  simplificarse de vuelta a un chequeo síncrono de `_usuario.PUEDE_PRESUPUESTAR`.
- [Riesgo] Mensaje interno duplicado (ver Decisions) puede resultar confuso para quien lee el
  historial del ticket → Mitigación: aceptado explícitamente arriba; documentado para que no se
  interprete como bug durante la implementación o el testing.
- [Trade-off] El nuevo SP de listado de usuarios no reutiliza `PROC_GET_USUARIOS_ACTIVOS` → una
  columna más en dos lugares (duplica el filtro de usuario activo), a cambio de cero riesgo sobre
  los ~12 formularios que ya dependen del SP existente.

## Migration Plan

Sin datos a migrar. La columna nueva nace en `0`/no habilitado para todos los usuarios existentes;
no rompe ningún flujo actual (nada la lee todavía). El desarrollador marca manualmente
`PUEDE_PRESUPUESTAR = 1` al usuario de Lore después de aplicado el script — paso manual fuera de
esta propuesta.
