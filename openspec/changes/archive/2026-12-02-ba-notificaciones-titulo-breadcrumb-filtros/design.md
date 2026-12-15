## Context

Ver `proposal.md` -- Why. Este change parte del estado real de `abm/notificaciones` ya aplicado por
`ba-formulario-notificaciones-portal` (confirmado vía `obtener_estado_formulario` sobre el formulario
`170771189`): grilla `GRID_NOTIFICACIONES` (`SELGRID`, clase `tabla-notificaciones`, 5 columnas:
`_HTML_FLECHA`, `_HTML_TEXTO_NOTIF`, `_HTML_TICKET`, `FECHA_HORA_TEXTO`, `_HTML_MARCAR_GRUPO`),
evento único `FORM_onLoad` y `GRID_NOTIFICACIONES_ONPINTARCELDA`. `PROC_LIST_NOTIF_MSJ_TICKET` ya
tiene (confirmado vía `extract_ddl`) la firma `(P_COD_USUARIO, P_COD_CLIENTE, P_INCLUIR_VISTAS)` con
columnas de salida que incluyen `VISTA`, `TITULO_TICKET`, `COLOR_REMITENTE`, `NOMBRE_REMITENTE`.

`JKMT_DONDE_SE_USA('PROC_LIST_NOTIF_MSJ_TICKET', NULL, NULL, NULL)` confirma 5 consumidores reales:
`abm/notificaciones` (`FORM_onLoad`), `abm/pruebaAdjuntos` (`FORM_onLoad`), `abm/detalleTicket`
(`FORM_SCRIPTS`), `abm/detalleTicketInterno` (`FORM_SCRIPTS`) -- más la campanita de `plantilla.js`
("Portal de Tickets"), que usa el mismo SP en su rama `P_INCLUIR_VISTAS = 0` pero no aparece en esa
búsqueda por no ser un `proceso`.

## Goals / Non-Goals

**Goals:**
- Resolver el filtrado de tipo/ticket/fecha en el `WHERE` del SP, sobre la rama
  `P_INCLUIR_VISTAS = 1` únicamente (la rama de la campanita, `= 0`, no cambia su comportamiento).
- No romper ningún consumidor existente del webservice.
- Reutilizar el mismo patrón visual de filtros que `abm/misTareas` (botón + contador + panel
  flotante + Aplicar/Limpiar).

**Non-Goals:**
- No se toca la grilla `GRID_NOTIFICACIONES` ni sus columnas/agrupamiento (eso es
  `ba-formulario-notificaciones-portal`, fuera de alcance acá).
- No se pagina el resultado -- se mantiene el tope `FIRST 100` ya existente, ahora sobre el conjunto
  ya filtrado.
- No se agrega un formulario de administración del catálogo `TIPO_NOTIF_TICKET` -- se consulta tal
  cual existe.

## Decisions

### Parámetros nuevos de `PROC_LIST_NOTIF_MSJ_TICKET`: `P_TIPOS_NOTIF`, `P_COD_RECLAMO`, `P_FECHA_DESDE`/`P_FECHA_HASTA`
- **`P_TIPOS_NOTIF BLOB SUB_TYPE 1 DEFAULT NULL`**: CSV de `COD_TIPO_NOTIF` separados por `;` (mismo
  formato que `PROC_MARCAR_GRUPO_NOTIF_TICKET`, convención de "llamadas en bloque" de
  `jk3-javascript-conventions`) -- varios checks marcados a la vez sin loop ni múltiples parámetros
  posicionales. `NULL`/vacío = sin filtro de tipo (todos). Parseado token a token como entero dentro
  del SP, igual criterio de validación que `PROC_MARCAR_GRUPO_NOTIF_TICKET` (si un token no parsea,
  se ignora ese token en vez de fallar toda la consulta -- acá no hay mutación que proteger, es un
  filtro de lectura).
- **`P_COD_RECLAMO INTEGER DEFAULT NULL`**: filtro exacto por ticket. `NULL` = sin filtro.
- **`P_FECHA_DESDE DATE DEFAULT NULL` / `P_FECHA_HASTA DATE DEFAULT NULL`**: siguiendo
  `jk3-javascript-conventions` (un parámetro fecha sin hora es `DATE`, y cuando es el límite superior
  de un rango contra una columna `TIMESTAMP` es el SP quien agrega `23:59:59`), el filtro en el
  `WHERE` compara `N.FECHA_HORA >= :P_FECHA_DESDE` (00:00:00 implícito de `DATE`) y
  `N.FECHA_HORA <= :P_FECHA_HASTA + 'INTERVAL'` -- en la práctica,
  `N.FECHA_HORA < DATEADD(1 DAY TO :P_FECHA_HASTA)`, para incluir todo el día de hasta sin depender
  de un literal de hora. `NULL` en cualquiera de los dos = sin ese límite.
- **Contrato de retorno:** sin cambios -- sigue siendo un SP invocado directo por la app externa, el
  contrato `RESULTADO`/`MENSAJE_ERROR` ya existente se mantiene tal cual (`firebird-conventions`).
- **Los 4 parámetros nuevos solo aplican dentro de la rama `P_INCLUIR_VISTAS = 1`** -- la rama `= 0`
  (campanita) ignora estos parámetros por completo, preservando su comportamiento actual byte a
  byte.

### Webservice: todos los consumidores deben mandar los 4 parámetros nuevos
Igual que ocurrió al agregar `P_INCLUIR_VISTAS` en el change anterior: el `DEFAULT` del SP no alcanza
para omitir un parámetro desde la capa de webservice (`SELECT * FROM PROC(@A, @B, ...)` liga todos
los placeholders declarados en el SSQL). Se actualiza el webservice
(`modificar_webservice`/`agregar_parametro_webservice`) para declarar los 4 parámetros nuevos, y se
actualizan los 5 consumidores para mandarlos explícitos:
- `abm/notificaciones` (`FORM_onLoad` y el handler de "Aplicar"/"Limpiar" de este mismo change): manda
  los valores reales de los filtros vigentes (o los sentinels de "sin filtro" -- ver abajo -- cuando
  no hay ninguno aplicado).
- Los otros 4 (campanita, `pruebaAdjuntos`, `detalleTicket`, `detalleTicketInterno`): no tienen UI de
  filtro, mandan siempre los sentinels de "sin filtro" para preservar su comportamiento actual.
- **Sentinels, no `null`:** `WebserviceJKMT` descarta claves `null` del payload (mismo gotcha ya
  documentado para `P_COD_CLIENTE`). Para `P_TIPOS_NOTIF` el sentinel es cadena vacía `''`; para
  `P_COD_RECLAMO`, `0` (no existe `COD_RECLAMO = 0` real); para `P_FECHA_DESDE`/`P_FECHA_HASTA`, un
  valor fuera de rango real del sistema en vez de vacío -- a definir el literal exacto en
  `tasks.md`/implementación revisando si el SP tolera mejor `''` o una fecha centinela; en cualquier
  caso el SP trata ese sentinel como "sin filtro" explícitamente, nunca comparando contra `NULL` de
  SQL para estos 4.

### Catálogo de tipos: `TIPO_NOTIF_TICKET` consultado al abrir el panel
El panel de filtros arma sus checks a partir de una consulta a `TIPO_NOTIF_TICKET` (vía el
webservice ya usado por el join existente del propio `PROC_LIST_NOTIF_MSJ_TICKET`, o un
`PROC_LIST_TIPO_NOTIF_TICKET` nuevo si no existe ya un webservice de catálogo para esa tabla --
confirmar con `listar_webservices` filtrando por `TIPO_NOTIF` antes de crear uno nuevo, para no
duplicar). Se arma una vez al cargar el formulario, no en cada apertura del panel.

### UI: mismo patrón que `abm/misTareas`
- `BTN_FILTROS_NOTIF` (botón + contador) abre/cierra `PANEL_FILTROS_NOTIF` (panel flotante).
- Checks de tipo dentro del panel: uno por fila de `TIPO_NOTIF_TICKET`, generados dinámicamente
  (misma lógica que un `SELECT AJAX` pero como checks, no select -- varios tipos a la vez).
- `INPUT_COD_RECLAMO_FILTRO_NOTIF`: input numérico simple (no `SELECT AJAX`, es un número libre).
- `FECHA_DESDE_FILTRO_NOTIF` / `FECHA_HASTA_FILTRO_NOTIF`: tipo de control `INPUT DATE2`
  (`jk3-javascript-conventions`), convertidos con `moment.js` de `DD/MM/YYYY` a `YYYY-MM-DD` antes de
  mandarlos al webservice.
- `BTN_BUSCAR_FILTROS_NOTIF` / `BTN_LIMPIAR_FILTROS_NOTIF`: mismo rol que
  `BTN_BUSCAR_FILTROS`/`BTN_LIMPIAR_FILTROS` de `abm/misTareas`.
- Eventos armados con `crear_evento_control` sobre cada botón (no `crear_evento_columna_grilla`,
  estos controles no son de grilla).

### Recarga en vivo: reutilizar el canal de la campanita, sin duplicar la conexión
`plantilla.js` ya mantiene la conexión SignalR (`ControlesChat`) y expone el callback de
`onNotifMsjTicketRecibido_U<COD_USUARIO>`/`_C<COD_CLIENTE>` para actualizar el badge de la campanita.
`abm/notificaciones` no abre una conexión propia -- se suscribe al mismo evento ya cableado por
`plantilla.js` (revisar en `plantilla.js` el punto exacto donde se dispara ese callback y enganchar
ahí un segundo listener, o exponer un hook/callback-list si `plantilla.js` solo soporta un handler
fijo hoy -- a resolver en la implementación revisando el código real antes de asumir la forma exacta
del enganche).

## Risks / Trade-offs

- [Agregar 4 parámetros a un SP con 5 consumidores reales, ninguno de ellos tocado todavía] →
  mitigado actualizando los 5 en la misma tanda de cambios (ver tasks.md), antes de recompilar
  cualquiera de los formularios afectados.
- [`plantilla.js` podría no soportar más de un handler para el mismo evento de notificación en vivo]
  → si el mecanismo actual es un callback único (no una lista de listeners), hace falta modificar
  `plantilla.js` para soportar múltiples suscriptores -- impacto a confirmar al revisar el código
  real, no asumido de antemano.
- [Sentinel para fecha "sin filtro" sin un valor obviamente seguro, a diferencia de `COD_RECLAMO = 0`]
  → se prefiere resolver con `NULL` real de SQL para fechas en vez de un sentinel, ya que
  `WebserviceJKMT` descarta `null` del *payload JS*, pero no impide mandar explícitamente el string
  `''`/omitir el campo si el SP ya maneja `P_FECHA_DESDE IS NULL`/cadena vacía como equivalentes --
  a confirmar el comportamiento exacto de conversión del webservice para un `DATE` vacío durante la
  implementación.

## Migration Plan

El script de `ALTER PROCEDURE PROC_LIST_NOTIF_MSJ_TICKET` es retrocompatible (parámetros nuevos con
`DEFAULT`, rama `P_INCLUIR_VISTAS = 0` sin cambios). Se escribe en
`db-scripts/notificaciones-mensaje-ticket/pendientes/` y espera confirmación explícita antes de
aplicarse. No hay datos a migrar. El webservice y los 5 consumidores se actualizan en la misma tanda
para no dejar una ventana donde el SP ya pida 4 parámetros nuevos pero algún consumidor siga mandando
solo 3.
