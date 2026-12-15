**Tarea JKmate:** #7103 -- Separar notificaciones vistas y no vistas al agrupar por ticket (ABM Notificaciones)

## Why

En `abm/notificaciones`, una fila agrupada de tipo "mensaje nuevo" mezcla en un solo grupo (y un
solo texto) todas las notificaciones del ticket, vistas y no vistas por igual -- `notifTextoGrupo`
arma el texto usando `cant = grupo.notifs.length`, el total del grupo, sin separar por `VISTA`. Un
ticket con 13 notificaciones ya vistas y 1 nueva muestra "Tenés 14 mensajes nuevos" en vez de "1
mensaje nuevo", lo que engaña al usuario sobre cuánto hay realmente pendiente de leer -- y al
expandir el detalle, ve las 14 mezcladas en la misma lista, sin distinguir qué ya leyó. El problema
no es solo el número: es que lo visto y lo no visto conviven en la misma fila/grupo cuando deberían
ser conceptos separados. Además, el usuario no tiene forma de acotar la grilla a solo lo no leído
sin usar el panel de filtros avanzado (`notificaciones/panel-filtros`), que está pensado para
filtrar por tipo/ticket/fecha, no por estado de lectura.

## What Changes

- Para los tipos agrupables con texto de "última novedad" -- 1 ("mensaje nuevo"), 5 ("ticket
  asignado") y 6 ("evento de ticket agendado") -- separar el agrupamiento por ticket en dos grupos
  según `VISTA`, nunca un solo grupo mezclado:
  - Tipo 1: un grupo con las no vistas ("Tenés N mensajes nuevos en el ticket") y, si existen, otro
    con las vistas ("Tenés M mensajes vistos en el ticket"). El conteo (`N`/`M`) lo calcula
    `PROC_LIST_NOTIF_MSJ_TICKET` (columna agregada vía
    `COUNT(*) OVER (PARTITION BY COD_RECLAMO, TIPO_NOTIF, VISTA)`), no JS -- el cliente ya no cuenta
    ni filtra por `VISTA` para armar el texto.
  - Tipo 5/6: un grupo con las no vistas y, si existen, otro con las vistas -- mismo texto ya
    existente por grupo (nombre de quien asignó/agendó en negrita + ticket como link, parseado de
    `ESTADO_NUEVO` de la notificación más reciente de ESE grupo), sin contador nuevo -- separar
    evita que una reasignación no vista quede tapada/mezclada detrás de una asignación más vieja ya
    vista (o viceversa).
  Cada grupo separado es su propia fila de grilla, con su propio detalle expandible mostrando solo
  las notificaciones de ESE grupo. El resto de los `TIPO_NOTIF` (2, genéricos) sigue agrupando solo
  por ticket+tipo (sin separar por `VISTA`), sin cambios.
- Agregar, debajo del título de `abm/notificaciones`, un selector de vista "Todas" / "No leídas"
  con el mismo patrón visual/estructural `.selector-mostrar-grupo` / `.selector-mostrar-btn` que ya
  usa `misTicketsInterno` (clase `active` en el botón vigente).
- El selector arranca en "Todas" por defecto y, al cambiar de opción, recarga `GRID_NOTIFICACIONES`
  invocando de nuevo `PROC_LIST_NOTIF_MSJ_TICKET` -- reutilizando el parámetro `P_INCLUIR_VISTAS` que
  el SP ya acepta (hoy fijo en `1` en `notifArmarParametrosDestino`), sin agregar un parámetro nuevo
  ni un filtro client-side sobre los datos ya cargados.

## Capabilities

### New Capabilities
- `notificaciones/selector-todas-no-leidas`: selector de vista "Todas"/"No leídas" debajo del
  título del ABM, que alterna `P_INCLUIR_VISTAS` al recargar la grilla.

### Modified Capabilities
- `notificaciones/grilla-notificaciones-agrupadas`: el requirement de armado de texto por
  `TIPO_NOTIF` (tipos 1, 5 y 6) cambia su criterio de agrupamiento -- pasa de agrupar por
  ticket+tipo a agrupar por ticket+tipo+`VISTA`, generando dos filas cuando el ticket tiene ambos
  estados mezclados (tipo 1: "mensajes nuevos"/"mensajes vistos"; tipo 5/6: mismo texto ya
  existente, una fila por estado). El conteo de tipo 1 lo expone el SP, no se recalcula en JS.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771189-notificaciones/eventos/170771189-FORM_SCRIPTS.js`
  (`notifAgruparPorTicketYTipo`, `notifTextoGrupo`, `notifArmarParametrosDestino`,
  `notifCargarGrilla`) y `170771189-FORM_onLoad.js` (orden de carga si el selector necesita estado
  inicial). Estructura nueva: un control HTML para el selector (`.selector-mostrar-grupo`), ubicado
  debajo del título, antes de la grilla.
- **Tools MCP para el cambio estructural**: `crear_control` (control HTML del selector) +
  `crear_evento_control` (click de cada botón del selector) + `compilar_y_previsualizar` tras la
  tanda de cambios.
- **Cambios de BD**: SÍ -- `PROC_LIST_NOTIF_MSJ_TICKET` agrega una columna de conteo agregado por
  grupo (`CANT_GRUPO`, vía `COUNT(*) OVER (PARTITION BY COD_RECLAMO, TIPO_NOTIF, VISTA)`) en ambas
  ramas del `IF (:P_INCLUIR_VISTAS = 1)`, sin tocar el resto del contrato. Script en
  `db-scripts/notificaciones-mensaje-ticket/pendientes/`, ejecución solo tras confirmación explícita
  del desarrollador (ver `db-scripts/README.md`).
- **Dependencias nuevas**: ninguna -- `PROC_LIST_NOTIF_MSJ_TICKET` ya está linkeado al formulario.
