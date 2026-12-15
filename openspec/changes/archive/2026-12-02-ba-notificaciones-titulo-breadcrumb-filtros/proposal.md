**Tarea JKmate:** #7046 -- Agregar titulo/breadcrumb y panel de filtros (tipo, ticket, rango de fechas) a abm/notificaciones

## Why

`abm/notificaciones` ya existe y ya tiene su grilla agrupada funcionando (change
`ba-formulario-notificaciones-portal`, tarea #7039, confirmado aplicado contra la BD real vía
`obtener_estado_formulario`/`listar_webservices_del_formulario` -- ese change explicitó como
Non-Goal "no se implementa paginación ni filtros de fecha/tipo en la grilla"). Pero el formulario
sigue sin el encabezado estándar (título + breadcrumb) que tienen el resto de los `abm/*`, sin
inicializar la campanita de notificaciones en vivo, sin recarga automática ante notificaciones
nuevas, y sin ninguna forma de acotar el historial (hoy siempre trae hasta 100 registros sin
filtrar) por tipo, ticket o rango de fechas.

Este change depende de que `ba-formulario-notificaciones-portal` esté aplicado -- lo está -- y
construye sobre su estado final (grilla `GRID_NOTIFICACIONES` de 5 columnas, webservice
`PROC_LIST_NOTIF_MSJ_TICKET` ya con `P_INCLUIR_VISTAS`/`VISTA`/`TITULO_TICKET`/`COLOR_REMITENTE`),
en vez de sobre la descripción original de la tarea (que reflejaba el estado del formulario previo
a ese change).

## What Changes

- Se agrega encabezado estándar (`setBreadcrumb(...)`) e inicializado de la campanita
  (`inicializarCampanaNotificaciones()`) en `FORM_onLoad`, igual que el resto de los formularios del
  Portal de Tickets.
- La grilla se recarga sola (respetando los filtros vigentes) cuando llega una notificación nueva de
  cualquier `TIPO_NOTIF`, enganchándose al mismo canal `ControlesChat.ReSend` /
  `onNotifMsjTicketRecibido_U<COD_USUARIO>` (y `_C<COD_CLIENTE>`) que ya usa la campanita -- no un
  polling propio.
- Se agrega un botón de filtros con contador de filtros activos + panel flotante (mismo patrón que
  `abm/misTareas`): checks por tipo de notificación (catálogo real de `TIPO_NOTIF_TICKET`, no
  hardcodeado a los 2 tipos ya mapeados en el JS), input de número de ticket (`COD_RECLAMO`), y
  rango de fechas (desde/hasta sobre `FECHA_HORA`). Botones "Aplicar" y "Limpiar".
- **Modificado:** `PROC_LIST_NOTIF_MSJ_TICKET` suma 3 parámetros nuevos opcionales (tipo(s) de
  notificación, `COD_RECLAMO`, rango de fechas) que filtran la rama `P_INCLUIR_VISTAS = 1` en el
  `WHERE` (server-side, no sobre los registros ya traídos en el cliente). La rama
  `P_INCLUIR_VISTAS = 0` (campanita) no se toca.
- **Modificado:** el webservice `PROC_LIST_NOTIF_MSJ_TICKET` suma los parámetros nuevos a su SSQL.

## Capabilities

### New Capabilities
- `notificaciones/encabezado-estandar-y-recarga-en-vivo`: título + breadcrumb consistente con el
  resto de `abm/*`, inicializado de la campanita en el `onLoad`, y recarga automática de la grilla
  (respetando filtros vigentes) ante cualquier notificación nueva en vivo.
- `notificaciones/panel-filtros`: botón de filtros con contador de filtros activos, panel flotante
  con checks de tipo de notificación (catálogo `TIPO_NOTIF_TICKET`), filtro por número de ticket y
  por rango de fechas, resuelto server-side vía `PROC_LIST_NOTIF_MSJ_TICKET`.

### Modified Capabilities
<!-- `notificaciones/grilla-notificaciones-agrupadas` (del change ba-formulario-notificaciones-portal)
     todavía no existe bajo openspec/specs/ porque ese change no fue archivado -- no se declara acá
     como Modified Capability en sentido estricto de OpenSpec (requiere path existente bajo specs/),
     pero el filtrado agregado por este change SÍ se apoya en su resultado (misma grilla, mismo
     webservice). Ver Impact. -->

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/170771189-notificaciones` (`abm/notificaciones`) --
  `FORM_onLoad` (setBreadcrumb, inicializarCampanaNotificaciones, hook de recarga en vivo), control
  nuevo de botón de filtros + panel flotante (tools MCP `crear_control`/`modificar_control` según
  corresponda), sin tocar la grilla `GRID_NOTIFICACIONES` existente ni sus columnas.
- **Tools MCP para el cambio estructural:** `crear_control` (botón de filtros, panel, checks, input
  de ticket, inputs de fecha), `crear_evento_control`/`crear_evento_formulario` para los handlers
  nuevos, `modificar_webservice`/`consultar_parametros_webservice` para los parámetros nuevos de
  `PROC_LIST_NOTIF_MSJ_TICKET`.
- **Cambios de BD:** sí -- `ALTER PROCEDURE PROC_LIST_NOTIF_MSJ_TICKET` (retrocompatible, parámetros
  nuevos opcionales). Script en
  `db-scripts/notificaciones-mensaje-ticket/pendientes/` (se reutiliza esa carpeta -- no
  `db-scripts/notificaciones/` -- para mantener junto el historial de scripts que ya tocan este
  mismo procedure desde el change anterior). Sin cambios de tabla ni de índices.
- **Dependencias:** sin webservices/browsers/reportes nuevos a declarar en
  `dependencias/dependencias.json` -- se reutiliza `PROC_LIST_NOTIF_MSJ_TICKET`, ya linkeado.
- **Consumidores existentes de `PROC_LIST_NOTIF_MSJ_TICKET` (`JKMT_DONDE_SE_USA`, riesgo ALTO para
  todos por agregar parámetros de entrada -- ver tabla de riesgo de `jkmate-propose`), a no romper:**
  - `abm/notificaciones` (`FORM_onLoad`) -- el propio formulario de este change.
  - Campanita (`plantilla.js` de "Portal de Tickets", rama `P_INCLUIR_VISTAS = 0`, no detectada por
    `JKMT_DONDE_SE_USA` al no ser un `FORM_SCRIPTS` de un `proceso` sino código de plantilla, pero
    con el mismo riesgo).
  - `abm/pruebaAdjuntos` (`FORM_onLoad`).
  - `abm/detalleTicket` (`FORM_SCRIPTS`) -- consumidor no contemplado en la tarea original, detectado
    recién acá.
  - `abm/detalleTicketInterno` (`FORM_SCRIPTS`) -- idem.

  Los 5 deben seguir mandando los parámetros nuevos con su sentinel neutro (no `null`, ver convención
  ya aplicada para `P_COD_CLIENTE`) para no romper el binding de `WebserviceJKMT` -- los parámetros
  nuevos de este change van con `DEFAULT` en el SP pero, igual que `P_INCLUIR_VISTAS` en el change
  anterior, el webservice liga todos los placeholders de su SSQL siempre, así que hace falta revisar
  si conviene versionar el SSQL del webservice (parámetros opcionales) o actualizar los 5 llamadores.
  Queda para `design.md` decidir el enfoque concreto.
