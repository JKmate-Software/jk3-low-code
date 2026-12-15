# panel-filtros Specification

## Purpose

Permite acotar server-side el historial que trae `GRID_NOTIFICACIONES` en `abm/notificaciones` por
tipo de notificación, número de ticket y rango de fechas, con el mismo patrón de botón + contador +
panel flotante que ya usa `abm/misTareas`.

## Requirements

### Requirement: Botón de filtros con contador de filtros activos
`abm/notificaciones` SHALL mostrar un botón `BTN_FILTROS` (evento `BTN_FILTROS_NOTIF_CLICK`) que
abre/cierra un panel flotante (`toggleFiltrosPopoverNotif`) y SHALL mostrar junto a él un contador
(`actualizarContadorFiltrosNotif`) con la cantidad de filtros actualmente aplicados (tipo(s)
seleccionados, ticket, fecha desde, fecha hasta cuentan cada uno por separado), igual que
`actualizarContadorFiltrosTareas` en `abm/misTareas`. El contador SHALL NOT mostrarse (o mostrar 0)
cuando no hay ningún filtro aplicado.

#### Scenario: Sin filtros aplicados
- **WHEN** el usuario abre `abm/notificaciones` sin haber aplicado ningún filtro
- **THEN** el botón de filtros no muestra contador (o muestra 0)

#### Scenario: Dos filtros aplicados
- **WHEN** el usuario aplica un filtro de tipo y un filtro de ticket
- **THEN** el contador del botón de filtros muestra "2"

### Requirement: Panel de filtros con checks de tipo, ticket y rango de fechas
El panel flotante `PANEL_FILTROS_NOTIF` SHALL incluir: un check nativo por cada `COD_TIPO_NOTIF` de
`TIPO_NOTIF_TICKET` dado de alta (`CHK_TIPO_NOTIF_1`..`CHK_TIPO_NOTIF_6`, uno por tipo real confirmado
por consulta a la tabla -- controles fijos agregados con `crear_control`, no renderizados
dinámicamente por JS contra el catálogo en cada apertura del formulario), un input numérico
`INPUT_COD_RECLAMO_FILTRO_NOTIF` (número de ticket), y dos inputs de fecha
(`FECHA_DESDE_FILTRO_NOTIF`, `FECHA_HASTA_FILTRO_NOTIF`) para acotar `FECHA_HORA`. Un nuevo
`COD_TIPO_NOTIF` dado de alta en `TIPO_NOTIF_TICKET` después de este change requiere agregar su check
correspondiente como tarea de desarrollo aparte -- no aparece solo.

#### Scenario: Catálogo de tipos vigente al implementar
- **WHEN** `TIPO_NOTIF_TICKET` tiene dados de alta los 6 `COD_TIPO_NOTIF` vigentes (1 a 6)
- **THEN** el panel de filtros muestra 6 checks (`CHK_TIPO_NOTIF_1`..`CHK_TIPO_NOTIF_6`), uno por cada
  tipo, con su `TITULO` correspondiente

#### Scenario: Filtrar por "Ticket asignado"
- **WHEN** el usuario tilda `CHK_TIPO_NOTIF_5` ("Ticket asignado") y hace click en
  `BTN_BUSCAR_FILTROS_NOTIF`
- **THEN** `PROC_LIST_NOTIF_MSJ_TICKET` se invoca con `P_TIPOS_NOTIF` incluyendo `5`, y la grilla
  muestra solo notificaciones con `TIPO_NOTIF = 5`

#### Scenario: Filtrar por "Evento de ticket agendado"
- **WHEN** el usuario tilda `CHK_TIPO_NOTIF_6` ("Evento de ticket agendado") y hace click en
  `BTN_BUSCAR_FILTROS_NOTIF`
- **THEN** `PROC_LIST_NOTIF_MSJ_TICKET` se invoca con `P_TIPOS_NOTIF` incluyendo `6`, y la grilla
  muestra solo notificaciones con `TIPO_NOTIF = 6`

#### Scenario: Combinar tipos nuevos y existentes
- **WHEN** el usuario tilda `CHK_TIPO_NOTIF_5`, `CHK_TIPO_NOTIF_6` y `CHK_TIPO_NOTIF_1` y hace click
  en `BTN_BUSCAR_FILTROS_NOTIF`
- **THEN** `PROC_LIST_NOTIF_MSJ_TICKET` se invoca con `P_TIPOS_NOTIF` incluyendo `1`, `5` y `6`, y la
  grilla muestra la unión de notificaciones de esos tres tipos

### Requirement: "Aplicar" filtra server-side y cierra el panel
El botón `BTN_BUSCAR_FILTROS_NOTIF` (función `aplicarFiltrosNotif`) SHALL leer los valores vigentes
del panel, invocar de nuevo `PROC_LIST_NOTIF_MSJ_TICKET` con los parámetros de filtro
correspondientes (tipo(s) como CSV vía `P_TIPOS_NOTIF`, `P_COD_RECLAMO`, rango de fechas
`P_FECHA_DESDE`/`P_FECHA_HASTA`), actualizar el contador de filtros activos, recargar
`GRID_NOTIFICACIONES` con el resultado filtrado (`notifCargarGrilla`), y cerrar el panel. El filtrado
SHALL resolverse en el `WHERE` del procedure (server-side) y no sobre los registros ya cargados en el
cliente.

#### Scenario: Aplicar filtro de ticket puntual
- **WHEN** el usuario ingresa `COD_RECLAMO = 456` en `INPUT_COD_RECLAMO_FILTRO_NOTIF` y hace click en
  `BTN_BUSCAR_FILTROS_NOTIF`
- **THEN** `PROC_LIST_NOTIF_MSJ_TICKET` se invoca de nuevo con `P_COD_RECLAMO = 456`, la grilla
  muestra solo notificaciones de ese ticket, el contador pasa a "1" y el panel se cierra

#### Scenario: Aplicar rango de fechas incluye los límites del día
- **WHEN** el usuario ingresa `FECHA_DESDE_FILTRO_NOTIF` = hoy y `FECHA_HASTA_FILTRO_NOTIF` = hoy y
  hace click en `BTN_BUSCAR_FILTROS_NOTIF`
- **THEN** el filtro aplicado cubre desde las 00:00:00 de hoy hasta las 23:59:59 de hoy (`FECHA_HORA`
  dentro de ese rango), sin excluir notificaciones de última hora del día

### Requirement: "Limpiar" resetea todos los filtros
El botón `BTN_LIMPIAR_FILTROS_NOTIF` (función `limpiarFiltrosNotif`) SHALL resetear cada control del
panel (ningún `CHK_TIPO_NOTIF_*` marcado, incluyendo `CHK_TIPO_NOTIF_5` y `CHK_TIPO_NOTIF_6`,
`INPUT_COD_RECLAMO_FILTRO_NOTIF` vacío, `FECHA_DESDE_FILTRO_NOTIF`/`FECHA_HASTA_FILTRO_NOTIF`
vacíos), volver a invocar `PROC_LIST_NOTIF_MSJ_TICKET` sin parámetros de filtro (mismos sentinels de
"sin filtro", mismo comportamiento que antes de este change), y dejar el contador en 0.

#### Scenario: Limpiar con filtros aplicados
- **WHEN** el usuario tiene un filtro de tipo y un rango de fechas aplicados y hace click en
  `BTN_LIMPIAR_FILTROS_NOTIF`
- **THEN** la grilla vuelve a mostrar el historial completo (hasta 100, sin filtrar) y el contador
  queda en 0

#### Scenario: Limpiar con los tipos nuevos tildados
- **WHEN** el usuario tiene `CHK_TIPO_NOTIF_5` y `CHK_TIPO_NOTIF_6` tildados y hace click en
  `BTN_LIMPIAR_FILTROS_NOTIF`
- **THEN** ambos checks quedan destildados junto con el resto del panel, y el contador queda en 0
