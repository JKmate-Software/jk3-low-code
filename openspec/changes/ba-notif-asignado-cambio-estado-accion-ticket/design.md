## Context

Ver proposal.md - Why. Estado actual relevante (verificado contra DDL en vivo y código real, no
contra documentación vieja):

- `TIPO_NOTIF_TICKET` (catálogo, valores 1-6) y `NOTIF_MENSAJE_TICKET` (`COD_NOTIF_MENSAJE_TICKET`,
  `COD_RECLAMO`, `COD_MENSAJE_CLIENTE` nullable, `COD_USUARIO_DESTINO` nullable,
  `COD_CLIENTE_DESTINO` nullable, `VISTA`, `FECHA_HORA`, `TIPO_NOTIF`, `ESTADO_NUEVO
  VARCHAR(50)`). El alta la centraliza `PROC_INS_NOTIF_MSJ_TICKET`, que exige exactamente uno de
  `P_COD_USUARIO_DESTINO`/`P_COD_CLIENTE_DESTINO` y `P_ESTADO_NUEVO` obligatorio solo para tipo 2.
- `COD_USUARIO_ASIGNADO` no es una columna física de `RECLAMOS`: es `COD_USUARIO_DESTINO` de la fila
  **vigente** de `DET_RECLAMOS_CLIENTES` (patrón `FIRST 1 ... NOT EXISTS` por `FECHA_ORDEN`/
  `COD_MENSAJE_CLIENTE`, igual que el resto de los SPs del módulo). `PROC_GET_INFO_TICKET_PORTAL` ya
  resuelve este valor con ese patrón; `PROC_CERRAR_TICKET_PORTAL`/`PROC_ASOCIAR_FACTURA_TICKET`/
  `PROC_GRABAR_EVT_TICKETS` pueden leerlo con el mismo `SELECT FIRST 1` sobre `DET_RECLAMOS_CLIENTES`
  filtrando por el mismo `COD_RECLAMO`, sin joins adicionales.
- La notificación al cliente (`TIPO_NOTIF = 2`, cambio de categoría de `ESTADO`) se decide **del lado
  del cliente JS** de `detalleTicketInterno`, en `cargarInformacionTicket()` (único punto que procesa
  la respuesta de `PROC_GET_INFO_TICKET_PORTAL` tras cualquier recarga), comparando el flag
  `estadoActual.estadoAnteriorParaNotifCliente` (seteado antes de cada acción que puede cambiar
  `ESTADO`: `BTN_GUARDAR_INFO_CLICK`, `PROC_CERRAR_TICKET_PORTAL`, `PROC_ASOCIAR_FACTURA_TICKET`,
  apertura del iframe de `emisioncomprobantev2`) contra el `ESTADO` recién cargado, y llamando
  `notificarCambioEstadoACliente()`, que invoca `PROC_INS_NOTIF_MSJ_TICKET` directamente (no pasa por
  `PROC_INS_MEN_TICKET_PORTAL`). La única vía que NO pasa por `cargarInformacionTicket()` es agendar
  un evento (`PROC_GRABAR_EVT_TICKETS`, que corre en el iframe de `agendaEventoTickets` sin callback
  directo a `detalleTicketInterno`): ese SP ya inserta la notificación al cliente server-side y
  expone `HUBO_CAMBIO_ESTADO`/`COD_CLIENTE_NOTIF` para que el JS de `agendaEventoTickets` emita el
  socket.
- `PROC_INS_MEN_TICKET_PORTAL` (el que guarda `BTN_GUARDAR_INFO_CLICK`) no notifica cambio de estado
  server-side; solo arma el hito textual. Sí notifica "ticket asignado" (`TIPO_NOTIF = 5`)
  server-side cuando `P_COD_USUARIO_DESTINO <> P_COD_USUARIO`, siguiendo el mismo patrón que
  `PROC_GRABAR_EVT_TICKETS` usa para "evento agendado" (`TIPO_NOTIF = 6`): comparar actor vs.
  destino, insertar solo si difieren, exponer flags de salida, que el JS llame
  `ControlesChat.Send("U"+cod, ...)` envuelto en try/catch (necesario porque sin destinatario
  conectado dispara un `alert()` nativo).
- `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`: `agruparNotifMensajeNuevoPorTicket()` agrupa
  **solo** `TIPO_NOTIF = 1`; `cargarListadoDropdownCampana()` arma el bloque de tipo 2 **sin**
  agrupar (un `<div>` por fila); `textoToastNotif()`/`datosAvatarToastNotif()` replican el mismo
  criterio de texto/avatar por tipo para el toast individual.
- `abm/notificaciones` (grilla) ya generaliza el agrupamiento por ticket a **cualquier** `TIPO_NOTIF`
  (spec `notificaciones/grilla-notificaciones-agrupadas`), a diferencia del dropdown de la campanita
  -- son dos implementaciones independientes del mismo criterio, no código compartido.

## Goals / Non-Goals

**Goals:**
- Notificar al asignado con el menor cambio de superficie posible, reusando el flujo client-side ya
  centralizado en `cargarInformacionTicket()` para las 4 vías que pasan por ahí (guardar edición,
  cerrar, asociar factura, asociar presupuesto), y solo tocando un SP (`PROC_GRABAR_EVT_TICKETS`)
  para la única vía 100% server-side (agendar evento).
- Un solo tipo de catálogo nuevo (`TIPO_NOTIF = 7`) con dos campos opcionales (`ESTADO_NUEVO`/
  `ACCION_NUEVA`, al menos uno no nulo) en vez de un tipo por combinación, para no explotar el
  catálogo ni duplicar lógica de agrupamiento/texto.

**Non-Goals:**
- No se toca `PROC_INS_MEN_TICKET_PORTAL`, `PROC_CERRAR_TICKET_PORTAL` ni
  `PROC_ASOCIAR_FACTURA_TICKET` del lado servidor: la detección para esas 3 vías (más la de
  presupuesto) es 100% client-side, reusando datos que `PROC_GET_INFO_TICKET_PORTAL` ya devuelve.
- No se define un texto/avatar "real" (persona) para `TIPO_NOTIF = 7`: sigue el mismo criterio que
  `TIPO_NOTIF = 2` (tipo sin persona asociada, sin avatar).
- No se audita el histórico de "Accion" en ningún otro lado: la Accion vigente antes de guardar se
  obtiene snapshoteando `datos.RESULTADO`/`COD_RESULTADO_RECLAMO_VIGENTE` ya presente en la respuesta
  de `PROC_GET_INFO_TICKET_PORTAL`, igual mecanismo que ya usa `ESTADO`.
- No se cambia el conteo del badge (`PROC_GET_CANT_NOTIF_MSJ_TICKET`): se asume que cuenta por
  destino sin filtrar por tipo, así que el tipo 7 ya suma al badge sin tocarlo (confirmar en
  `apply`, tarea de la lista de abajo).

## Decisions

### 1. Un solo `TIPO_NOTIF` nuevo (7) con dos campos opcionales, no uno por combinación
**Alternativas consideradas**: (a) tres tipos nuevos (solo estado / solo accion / unificado); (b)
reusar `TIPO_NOTIF = 2` agregando `COD_USUARIO_DESTINO` opcional. Se descarta (a) por explotar el
catálogo y duplicar texto/agrupamiento tres veces. Se descarta (b) porque `PROC_INS_NOTIF_MSJ_TICKET`
exige históricamente *exactamente uno* de `COD_USUARIO_DESTINO`/`COD_CLIENTE_DESTINO` por fila, y
mezclar semántica cliente/asignado en el mismo tipo complica el filtro de agrupamiento (hoy
`TIPO_NOTIF = 2` siempre significa "al cliente"). Un tipo nuevo, con `COD_USUARIO_DESTINO`
obligatorio y los dos campos de texto opcionales (al menos uno no nulo), separa limpiamente la
semántica y reusa el 90% del código de agrupamiento/texto que ya distingue por `TIPO_NOTIF`.

### 2. Detección client-side en `cargarInformacionTicket()` para 4 de las 5 vías
Ya es el único punto que compara `ESTADO` antes/después para decidir la notificación al cliente. Se
generaliza para, en el mismo lugar, calcular también si corresponde notificar al asignado (estado) y
-- solo si el flag de Accion fue seteado por `BTN_GUARDAR_INFO_CLICK` -- si corresponde por Accion,
antes de descartar los flags. Evita modificar 3 SPs (`PROC_INS_MEN_TICKET_PORTAL`,
`PROC_CERRAR_TICKET_PORTAL`, `PROC_ASOCIAR_FACTURA_TICKET`) que hoy no necesitan ningún cambio de
firma ni de lógica de negocio -- la notificación al asignado se resuelve enteramente con datos que
`PROC_GET_INFO_TICKET_PORTAL` ya devuelve (`COD_USUARIO_ASIGNADO`, `ESTADO`, resultado/Accion
vigente) y con una llamada adicional a `PROC_INS_NOTIF_MSJ_TICKET` (webservice ya declarado en el
formulario). Esto reduce drásticamente el impacto (`JKMT_DONDE_SE_USA`, ver más abajo): cero SPs
nuevos modificados fuera de `PROC_INS_NOTIF_MSJ_TICKET`/`PROC_LIST_NOTIF_MSJ_TICKET` para estas 4
vías.

**Riesgo aceptado**: el flag de "Accion anterior" debe snapshotearse únicamente antes de
`BTN_GUARDAR_INFO_CLICK` (único punto con selector de Accion independiente) y consumirse una sola vez
en la próxima `cargarInformacionTicket()`, igual patrón "consumir y volver a `undefined`" que ya usa
`estadoAnteriorParaNotifCliente` -- replicar ese patrón exactamente para no reintroducir el bug que
ese flag ya resuelve (notificar en una recarga no relacionada con un guardado).

### 3. `PROC_GRABAR_EVT_TICKETS` se extiende server-side, análogo a `HUBO_CAMBIO_ESTADO`/`COD_CLIENTE_NOTIF`
Es la única vía sin callback JS directo en `detalleTicketInterno` (corre en el iframe de
`agendaEventoTickets`, que ya lee `HUBO_CAMBIO_ESTADO`/`COD_CLIENTE_NOTIF` y
`HUBO_NOTIF_AGENDA`/`COD_USUARIO_NOTIF_AGENDA` de este mismo SP). Se agrega el tercer par
`HUBO_NOTIF_ASIGNADO`/`COD_USUARIO_NOTIF_ASIGNADO`, calculado con el mismo patrón ya usado para
`COD_USUARIO_NOTIF_AGENDA` (resolver el asignado vigente vía `DET_RECLAMOS_CLIENTES`, comparar contra
`P_COD_USUARIO_ACTOR`). Esta vía solo cubre la variante "solo estado" (agendar un evento no permite
elegir una Accion independiente), consistente con el alcance de la tarea.

### 4. Agrupamiento del dropdown de campana: generalizar `agruparNotifMensajeNuevoPorTicket` a una lista de tipos
Hoy la función agrupa en duro `TIPO_NOTIF === 1`. Se generaliza para recibir el/los `TIPO_NOTIF` a
agrupar (o se agrega un segundo agrupador paralelo para tipo 7, a definir en `apply` según cuál
cambio sea menos invasivo sobre el código real), reemplazando el bloque hoy no agrupado de tipo 2
-- que se deja como está, sin agrupar, porque ningún requirement pide agruparlo (`TIPO_NOTIF = 2`
sigue siendo cliente-only y el comportamiento actual, no tocado, ya es spec vigente) -- por un bloque
que sí agrupa tipo 7, con el texto de 3 variantes descripto en la spec.

## Risks / Trade-offs

- [El flag "Accion anterior" solo se setea en `BTN_GUARDAR_INFO_CLICK`] → si en el futuro otra vía
  permite elegir Accion independientemente, hay que replicar el snapshot ahí; documentado como
  supuesto explícito en la spec ("Esta variante solo aplica al guardado de edición").
- [`PROC_GET_CANT_NOTIF_MSJ_TICKET` podría filtrar por una lista cerrada de `TIPO_NOTIF` en vez de
  contar todo lo no visto del destino] → si al explorar en `apply` se confirma que filtra tipos, hay
  que sumar 7 a esa lista (tarea explícita, no asumir que "ya funciona").
- [`PROC_LIST_NOTIF_MSJ_TICKET` calcula `CANT_GRUPO` con `PARTITION BY COD_RECLAMO, TIPO_NOTIF,
  VISTA` -- ya genérico] → agregar `ACCION_NUEVA` a la proyección es aditivo (riesgo BAJO, ver
  impacto), no debería afectar ese cálculo.
- [Dos llamadas a `PROC_INS_NOTIF_MSJ_TICKET` en la misma transacción lógica del cliente (una para
  cliente, otra para asignado) no son atómicas entre sí a nivel de una sola transacción Firebird,
  porque cada `WebserviceJKMT.Ejecutar` es su propia llamada] → aceptado: ya es el patrón existente
  (la notificación al cliente tampoco es atómica con el guardado en sí); un fallo de red entre ambas
  llamadas puede dejar notificada una punta y no la otra, igual que hoy puede pasar con el cliente.

## Impacto de objetos existentes modificados (`JKMT_DONDE_SE_USA`)

- `PROC_INS_NOTIF_MSJ_TICKET` (agrega `P_ACCION_NUEVA` opcional, cambia validación interna, misma
  firma de salida): consumido por `abm/detalleTicket` y `abm/detalleTicketInterno` (`FORM_SCRIPTS`).
  Riesgo BAJO (agregar parámetro de entrada **opcional** sin tocar los existentes; si
  `WebserviceJKMT.Ejecutar` no permite parámetros opcionales sin declarar, confirmar en `apply` si
  hace falta declarar el parámetro nuevo en el webservice igual, aunque no todos los llamadores lo
  manden -- ver convención "prohibido enviar parámetros no definidos", que solo bloquea *mandar* un
  parámetro no declarado, no *no mandar* uno declarado y opcional).
- `PROC_LIST_NOTIF_MSJ_TICKET` (agrega `ACCION_NUEVA` a la proyección, mismo WHERE): consumido por
  `abm/detalleTicket`, `abm/detalleTicketInterno`, `abm/notificaciones` (`FORM_SCRIPTS` y
  `FORM_onLoad`) y `abm/pruebaAdjuntos` (`FORM_onLoad`). Riesgo BAJO (agregar campo de salida).
- `PROC_GRABAR_EVT_TICKETS` (agrega `HUBO_NOTIF_ASIGNADO`/`COD_USUARIO_NOTIF_ASIGNADO` de salida,
  lógica interna nueva, misma entrada): consumido únicamente por `abm/agendaEventoTickets`
  (`FORM_SCRIPTS`). Riesgo BAJO (agregar campos de salida + lógica interna, sin tocar la entrada).
- Sin consumidores Delphi a revisar: `DELPHI_SRC_PATH` no está configurado en este entorno (el
  desarrollador no usa código Delphi).
- `PROC_INS_MEN_TICKET_PORTAL`, `PROC_CERRAR_TICKET_PORTAL`, `PROC_ASOCIAR_FACTURA_TICKET`: **no se
  modifican** (decisión 2), así que no aplica impacto aunque tengan consumidores propios
  (`abm/detalleTicket`, `abm/detalleTicketInterno`, `abm/pruebaAdjuntos`).

## Open Questions

- Ubicación exacta del código de `abm/notificaciones` que arma el texto/agrupamiento (¿reimplementa
  el criterio de `cargarListadoDropdownCampana` en su propio `FORM_SCRIPTS.js`, o importa algo de
  `plantilla.js`?): a confirmar en la exploración de `apply`, no cambia la spec ni el alcance, solo
  dónde se edita.
- Si `PROC_GET_CANT_NOTIF_MSJ_TICKET` filtra por tipo (ver Riesgo): a confirmar leyendo su DDL en
  `apply`; si filtra, sumar una task puntual para agregar el tipo 7 a la lista.
